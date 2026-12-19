import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:keynote_client/keynote_client.dart';

import '../core/sync_theme.dart';

/// Custom dark-glass Scene Builder bottom sheet with zero stock Material boxes.
Future<Scene?> showSceneBuilderSheet(
  BuildContext context, {
  required int roomId,
  required String roomTitle,
  Scene? existing,
  required int nextSortOrder,
}) {
  return showModalBottomSheet<Scene>(
    context: context,
    isScrollControlled: true,
    backgroundColor: const Color(0xFF100F16),
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
    ),
    builder: (_) => _SceneBuilderSheetBody(
      roomId: roomId,
      roomTitle: roomTitle,
      existing: existing,
      nextSortOrder: nextSortOrder,
    ),
  );
}

class _SceneBuilderSheetBody extends StatefulWidget {
  const _SceneBuilderSheetBody({
    required this.roomId,
    required this.roomTitle,
    required this.existing,
    required this.nextSortOrder,
  });

  final int roomId;
  final String roomTitle;
  final Scene? existing;
  final int nextSortOrder;

  @override
  State<_SceneBuilderSheetBody> createState() => _SceneBuilderSheetBodyState();
}

class _SceneBuilderSheetBodyState extends State<_SceneBuilderSheetBody> {
  late String _selectedType;
  late final TextEditingController _titleCtrl;
  late final TextEditingController _wifiCtrl;
  late final TextEditingController _passCtrl;
  late final TextEditingController _urlCtrl;
  late final TextEditingController _descCtrl;
  String _dynamicKind = 'mini_app';
  final List<(TextEditingController, TextEditingController)> _rows = [];

  @override
  void initState() {
    super.initState();
    final existing = widget.existing;
    _selectedType = existing?.type ?? 'welcome';
    if (_selectedType == 'poll' || _selectedType == 'qa') {
      _selectedType = 'welcome';
    }

    _titleCtrl = TextEditingController(text: existing?.title ?? '');
    _wifiCtrl = TextEditingController();
    _passCtrl = TextEditingController();
    _urlCtrl = TextEditingController();
    _descCtrl = TextEditingController();

    if (existing != null) {
      if (_selectedType == 'dynamic') {
        try {
          final decoded = jsonDecode(existing.body) as Map<String, dynamic>;
          _dynamicKind = (decoded['kind'] ?? 'mini_app').toString();
          _urlCtrl.text = (decoded['url'] ?? '').toString();
          _descCtrl.text = (decoded['description'] ?? '').toString();
        } catch (_) {
          _descCtrl.text = existing.body;
        }
      } else {
        final lines = existing.body
            .split('\n')
            .map((e) => e.trim())
            .where((e) => e.isNotEmpty)
            .toList();
        final parsed = <(String, String)>[];
        for (final line in lines) {
          final lower = line.toLowerCase();
          if (_selectedType == 'schedule' &&
              (lower.startsWith('wi-fi:') || lower.startsWith('wifi:'))) {
            _wifiCtrl.text = line.substring(line.indexOf(':') + 1).trim();
          } else if (_selectedType == 'schedule' &&
              (lower.startsWith('pass:') || lower.startsWith('password:'))) {
            _passCtrl.text = line.substring(line.indexOf(':') + 1).trim();
          } else if (_selectedType == 'schedule' && line.contains('—')) {
            final idx = line.indexOf('—');
            parsed.add((
              line.substring(0, idx).trim(),
              line.substring(idx + 1).trim(),
            ));
          } else if (line.contains(':')) {
            final idx = line.indexOf(':');
            parsed.add((
              line.substring(0, idx).trim(),
              line.substring(idx + 1).trim(),
            ));
          } else {
            parsed.add(('', line));
          }
        }
        _resetRowsFromPairs(parsed);
      }
    } else {
      _resetRowsFromPairs([('', '')]);
    }
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _wifiCtrl.dispose();
    _passCtrl.dispose();
    _urlCtrl.dispose();
    _descCtrl.dispose();
    for (final pair in _rows) {
      pair.$1.dispose();
      pair.$2.dispose();
    }
    super.dispose();
  }

  void _resetRowsFromPairs(List<(String, String)> pairs) {
    for (final pair in _rows) {
      pair.$1.dispose();
      pair.$2.dispose();
    }
    _rows.clear();
    for (final p in pairs) {
      _rows.add((
        TextEditingController(text: p.$1),
        TextEditingController(text: p.$2),
      ));
    }
    if (_rows.isEmpty) {
      _rows.add((TextEditingController(), TextEditingController()));
    }
  }

  void _applyPreset(String preset) {
    setState(() {
      switch (preset) {
        case 'arrival':
          _selectedType = 'welcome';
          _titleCtrl.text = widget.roomTitle;
          _resetRowsFromPairs([
            ('Entrance', 'Main Lobby, Gate 1'),
            ('Seating', 'Power strips near front rows'),
            ('Up Next', 'Starting shortly'),
          ]);
        case 'schedule':
          _selectedType = 'schedule';
          _titleCtrl.text = 'Schedule';
          _wifiCtrl.text = 'EventGuest_5G';
          _passCtrl.text = 'Sync2026!';
          _resetRowsFromPairs([
            ('2:00 PM', 'Opening Keynote'),
            ('3:00 PM', 'Live Demo & Q&A'),
            ('4:00 PM', 'Wrap-up'),
          ]);
        case 'break':
          _selectedType = 'alert';
          _titleCtrl.text = 'Short Break';
          _resetRowsFromPairs([
            ('Location', 'Courtyard'),
            ('Resumes', 'In 15 minutes'),
          ]);
        case 'dynamic':
          _selectedType = 'dynamic';
          _titleCtrl.text = 'Interactive Experience';
          _dynamicKind = 'model3d';
          _descCtrl.text = 'Explore the venue floor plan in 3D.';
      }
    });
  }

  void _saveAndClose() {
    late String finalBody;
    if (_selectedType == 'dynamic') {
      finalBody = jsonEncode({
        'kind': _dynamicKind,
        'url': _urlCtrl.text.trim(),
        'description': _descCtrl.text.trim(),
      });
    } else {
      final parts = <String>[];
      if (_selectedType == 'schedule') {
        if (_wifiCtrl.text.trim().isNotEmpty) {
          parts.add('Wi-Fi: ${_wifiCtrl.text.trim()}');
        }
        if (_passCtrl.text.trim().isNotEmpty) {
          parts.add('Pass: ${_passCtrl.text.trim()}');
        }
      }
      for (final row in _rows) {
        final left = row.$1.text.trim();
        final right = row.$2.text.trim();
        if (left.isEmpty && right.isEmpty) continue;
        if (left.isNotEmpty && right.isNotEmpty) {
          parts.add(
            _selectedType == 'schedule' ? '$left — $right' : '$left: $right',
          );
        } else {
          parts.add(left.isNotEmpty ? left : right);
        }
      }
      finalBody = parts.join('\n');
    }

    Navigator.pop(
      context,
      Scene(
        id: widget.existing?.id,
        roomId: widget.roomId,
        type: _selectedType,
        title: _titleCtrl.text,
        body: finalBody,
        sortOrder: widget.existing?.sortOrder ?? widget.nextSortOrder,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        left: 22,
        right: 22,
        top: 12,
        bottom: MediaQuery.of(context).viewInsets.bottom + 22,
      ),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.86,
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 38,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Text(
                    widget.existing == null ? 'New Scene' : 'Edit Scene',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.4,
                    ),
                  ),
                  const Spacer(),
                  if (widget.existing == null)
                    PopupMenuButton<String>(
                      onSelected: _applyPreset,
                      color: const Color(0xFF1D1A26),
                      itemBuilder: (_) => const [
                        PopupMenuItem(
                          value: 'arrival',
                          child: Text(
                            'Arrival Info',
                            style: TextStyle(color: Colors.white),
                          ),
                        ),
                        PopupMenuItem(
                          value: 'schedule',
                          child: Text(
                            'Wi-Fi & Schedule',
                            style: TextStyle(color: Colors.white),
                          ),
                        ),
                        PopupMenuItem(
                          value: 'break',
                          child: Text(
                            'Break Notice',
                            style: TextStyle(color: Colors.white),
                          ),
                        ),
                        PopupMenuItem(
                          value: 'dynamic',
                          child: Text(
                            '3D / Interactive',
                            style: TextStyle(color: Colors.white),
                          ),
                        ),
                      ],
                      child: const SyncStatusPill(label: 'Templates'),
                    ),
                  const SizedBox(width: 6),
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(
                      Icons.close_rounded,
                      color: Colors.white60,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              _PillSelector(
                items: const [
                  ('welcome', 'Info'),
                  ('schedule', 'Schedule'),
                  ('alert', 'Notice'),
                  ('dynamic', 'Interactive'),
                ],
                selected: _selectedType,
                onSelect: (v) => setState(() => _selectedType = v),
              ),
              const SizedBox(height: 18),
              _GlassInput(
                label: 'HEADLINE',
                controller: _titleCtrl,
                hint: 'e.g. Main Hall, Floor 2',
              ),
              const SizedBox(height: 16),
              if (_selectedType == 'dynamic') ...[
                _PillSelector(
                  items: const [
                    ('mini_app', 'Mini-App'),
                    ('model3d', '3D / Map'),
                    ('video', 'Video'),
                  ],
                  selected: _dynamicKind,
                  onSelect: (v) => setState(() => _dynamicKind = v),
                ),
                const SizedBox(height: 14),
                _GlassInput(
                  label: _dynamicKind == 'model3d'
                      ? '3D MODEL / FLOOR PLAN URL (.GLB)'
                      : _dynamicKind == 'video'
                      ? 'VIDEO URL'
                      : 'INTERACTIVE WEB / GAME URL',
                  controller: _urlCtrl,
                  hint: 'https://...',
                ),
                const SizedBox(height: 14),
                _GlassInput(
                  label: 'ATTENDEE INSTRUCTIONS',
                  controller: _descCtrl,
                  hint: 'Short note shown on attendees\' screens',
                  maxLines: 3,
                ),
              ] else ...[
                if (_selectedType == 'schedule') ...[
                  Row(
                    children: [
                      Expanded(
                        child: _GlassInput(
                          label: 'WI-FI NETWORK',
                          controller: _wifiCtrl,
                          hint: 'SyncEvent_5G',
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _GlassInput(
                          label: 'PASSWORD',
                          controller: _passCtrl,
                          hint: 'Optional',
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                ],
                Text(
                  _selectedType == 'schedule' ? 'TIMELINE SLOTS' : 'DETAILS',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.55),
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.0,
                  ),
                ),
                const SizedBox(height: 8),
                ...List.generate(_rows.length, (i) {
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Row(
                      children: [
                        Expanded(
                          flex: 2,
                          child: _GlassInput(
                            controller: _rows[i].$1,
                            hint: _selectedType == 'schedule'
                                ? '2:00 PM'
                                : 'Entrance',
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          flex: 3,
                          child: _GlassInput(
                            controller: _rows[i].$2,
                            hint: _selectedType == 'schedule'
                                ? 'Opening Keynote'
                                : 'Gate 2, North',
                          ),
                        ),
                        if (_rows.length > 1)
                          IconButton(
                            onPressed: () {
                              setState(() {
                                final removed = _rows.removeAt(i);
                                removed.$1.dispose();
                                removed.$2.dispose();
                              });
                            },
                            icon: Icon(
                              Icons.remove_circle_outline_rounded,
                              color: Colors.white.withValues(alpha: 0.45),
                              size: 20,
                            ),
                          ),
                      ],
                    ),
                  );
                }),
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton.icon(
                    onPressed: () {
                      setState(() {
                        _rows.add((
                          TextEditingController(),
                          TextEditingController(),
                        ));
                      });
                    },
                    style: TextButton.styleFrom(
                      foregroundColor: Colors.white70,
                    ),
                    icon: const Icon(Icons.add_rounded, size: 18),
                    label: Text(
                      _selectedType == 'schedule' ? 'Add Time Slot' : 'Add Row',
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 18),
              FilledButton(
                onPressed: _saveAndClose,
                style: FilledButton.styleFrom(
                  backgroundColor: Colors.white,
                  foregroundColor: Colors.black,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: const Text(
                  'Save Scene',
                  style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PillSelector extends StatelessWidget {
  const _PillSelector({
    required this.items,
    required this.selected,
    required this.onSelect,
  });

  final List<(String, String)> items;
  final String selected;
  final ValueChanged<String> onSelect;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: const Color(0xFF181622),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white.withValues(alpha: 0.1)),
      ),
      child: Row(
        children: items.map((item) {
          final isSelected = item.$1 == selected;
          return Expanded(
            child: GestureDetector(
              onTap: () => onSelect(item.$1),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                padding: const EdgeInsets.symmetric(vertical: 10),
                decoration: BoxDecoration(
                  color: isSelected
                      ? Colors.white
                      : Colors.white.withValues(alpha: 0.0),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  item.$2,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: isSelected ? Colors.black : Colors.white70,
                    fontSize: 13,
                    fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}

class _GlassInput extends StatelessWidget {
  const _GlassInput({
    this.label,
    required this.controller,
    required this.hint,
    this.maxLines = 1,
  });

  final String? label;
  final TextEditingController controller;
  final String hint;
  final int maxLines;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (label != null) ...[
          Text(
            label!,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.55),
              fontSize: 11,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.0,
            ),
          ),
          const SizedBox(height: 6),
        ],
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: const Color(0xFF181622),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
          ),
          child: TextField(
            controller: controller,
            maxLines: maxLines,
            style: const TextStyle(color: Colors.white, fontSize: 14),
            decoration: InputDecoration(
              hintText: hint,
              hintStyle: TextStyle(
                color: Colors.white.withValues(alpha: 0.35),
                fontSize: 14,
              ),
              isDense: true,
              contentPadding: EdgeInsets.zero,
              border: InputBorder.none,
            ),
          ),
        ),
      ],
    );
  }
}
