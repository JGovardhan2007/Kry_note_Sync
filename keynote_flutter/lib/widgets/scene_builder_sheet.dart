import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:keynote_client/keynote_client.dart';

import '../client.dart';
import '../core/scene_theme_spec.dart';
import '../core/sync_theme.dart';
import '../core/wayfinding/venue_graph.dart';

/// Custom dark-glass Scene Builder bottom sheet with "Design It Yourself"
/// and "Make It with AI" modes.
Future<Scene?> showSceneBuilderSheet(
  BuildContext context, {
  required int roomId,
  required String roomTitle,
  String? hostToken,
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
      hostToken: hostToken,
      existing: existing,
      nextSortOrder: nextSortOrder,
    ),
  );
}

class _SceneBuilderSheetBody extends StatefulWidget {
  const _SceneBuilderSheetBody({
    required this.roomId,
    required this.roomTitle,
    required this.hostToken,
    required this.existing,
    required this.nextSortOrder,
  });

  final int roomId;
  final String roomTitle;
  final String? hostToken;
  final Scene? existing;
  final int nextSortOrder;

  @override
  State<_SceneBuilderSheetBody> createState() => _SceneBuilderSheetBodyState();
}

class _SceneBuilderSheetBodyState extends State<_SceneBuilderSheetBody> {
  String _builderMode = 'manual'; // 'manual' | 'ai'
  bool _generatingAi = false;
  String? _aiError;
  late final TextEditingController _aiPromptCtrl;

  late String _selectedType;
  late final TextEditingController _titleCtrl;
  late final TextEditingController _badgeCtrl;
  late final TextEditingController _wifiCtrl;
  late final TextEditingController _passCtrl;
  late final TextEditingController _nextRoomCtrl;
  late final TextEditingController _nextCodeCtrl;
  late final TextEditingController _nextWifiCtrl;
  late final TextEditingController _nextPassCtrl;
  late final TextEditingController _urlCtrl;
  late final TextEditingController _htmlCtrl;
  late final TextEditingController _descCtrl;
  late final TextEditingController _venueJsonCtrl;
  String _dynamicKind = 'custom';
  String _actionType = 'none';
  String _wayfindingDestinationId = 'f3_auditorium';
  SceneThemeSpec _selectedTheme = SceneThemeSpec.presets.first;
  final List<(TextEditingController, TextEditingController)> _rows = [];

  @override
  void initState() {
    super.initState();
    final existing = widget.existing;
    _selectedType = existing?.type ?? 'welcome';
    if (_selectedType == 'poll' || _selectedType == 'qa') {
      _selectedType = 'welcome';
    }

    _aiPromptCtrl = TextEditingController();
    _titleCtrl = TextEditingController(text: existing?.title ?? '');
    _badgeCtrl = TextEditingController();
    _wifiCtrl = TextEditingController();
    _passCtrl = TextEditingController();
    _nextRoomCtrl = TextEditingController();
    _nextCodeCtrl = TextEditingController();
    _nextWifiCtrl = TextEditingController();
    _nextPassCtrl = TextEditingController();
    _urlCtrl = TextEditingController();
    _htmlCtrl = TextEditingController();
    _descCtrl = TextEditingController();
    final defaultVenue = VenueConfig.sampleCampus();
    _venueJsonCtrl = TextEditingController(text: defaultVenue.toPrettyJson());
    _wayfindingDestinationId = defaultVenue.destinationNodeId;

    if (existing != null) {
      final parsedTheme = SceneThemeSpec.tryParseFromSceneBody(existing.body);
      if (parsedTheme != null) _selectedTheme = parsedTheme;
      if (_selectedType == 'wayfinding') {
        final parsed = VenueConfig.tryParse(existing.body);
        if (parsed != null) {
          _venueJsonCtrl.text = parsed.toPrettyJson();
          _wayfindingDestinationId = parsed.destinationNodeId;
        }
      } else if (_selectedType == 'dynamic') {
        try {
          final decoded = jsonDecode(existing.body) as Map<String, dynamic>;
          _dynamicKind = (decoded['kind'] ?? 'custom').toString();
          _badgeCtrl.text = (decoded['badge'] ?? '').toString();
          _urlCtrl.text = (decoded['model3dUrl'] ?? decoded['url'] ?? '')
              .toString();
          _htmlCtrl.text = (decoded['html'] ?? '').toString();
          _descCtrl.text = (decoded['description'] ?? '').toString();
          final action = decoded['action'];
          if (action is Map && action['type'] != null) {
            _actionType = action['type'].toString();
          }
        } catch (_) {
          _descCtrl.text = existing.body;
        }
      } else {
        final lines = SceneThemeSpec.stripThemeHeader(
          existing.body,
        ).split('\n').map((e) => e.trim()).where((e) => e.isNotEmpty).toList();
        final parsed = <(String, String)>[];
        for (final line in lines) {
          final lower = line.toLowerCase();
          if (_selectedType == 'schedule' &&
              (lower.startsWith('wi-fi:') || lower.startsWith('wifi:'))) {
            _wifiCtrl.text = line.substring(line.indexOf(':') + 1).trim();
          } else if (_selectedType == 'schedule' &&
              (lower.startsWith('pass:') || lower.startsWith('password:'))) {
            _passCtrl.text = line.substring(line.indexOf(':') + 1).trim();
          } else if (_selectedType == 'schedule' &&
              lower.startsWith('next room:')) {
            _nextRoomCtrl.text = line.substring(line.indexOf(':') + 1).trim();
          } else if (_selectedType == 'schedule' &&
              lower.startsWith('next code:')) {
            _nextCodeCtrl.text = line.substring(line.indexOf(':') + 1).trim();
          } else if (_selectedType == 'schedule' &&
              (lower.startsWith('next wi-fi:') ||
                  lower.startsWith('next wifi:'))) {
            _nextWifiCtrl.text = line.substring(line.indexOf(':') + 1).trim();
          } else if (_selectedType == 'schedule' &&
              (lower.startsWith('next pass:') ||
                  lower.startsWith('next password:'))) {
            _nextPassCtrl.text = line.substring(line.indexOf(':') + 1).trim();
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
    _aiPromptCtrl.dispose();
    _titleCtrl.dispose();
    _badgeCtrl.dispose();
    _wifiCtrl.dispose();
    _passCtrl.dispose();
    _nextRoomCtrl.dispose();
    _nextCodeCtrl.dispose();
    _nextWifiCtrl.dispose();
    _nextPassCtrl.dispose();
    _urlCtrl.dispose();
    _htmlCtrl.dispose();
    _descCtrl.dispose();
    _venueJsonCtrl.dispose();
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

  Future<void> _generateWithAi() async {
    final prompt = _aiPromptCtrl.text.trim();
    if (prompt.isEmpty || widget.hostToken == null) return;
    setState(() {
      _generatingAi = true;
      _aiError = null;
    });
    try {
      final scene = await client.room.generateSceneWithAi(
        widget.roomId,
        widget.hostToken!,
        prompt,
      );
      if (mounted) {
        Navigator.pop(context, scene);
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _aiError = e.toString();
          _generatingAi = false;
        });
      }
    }
  }

  void _saveAndClose() {
    late String finalBody;
    if (_selectedType == 'wayfinding') {
      final parsed =
          VenueConfig.tryParse(_venueJsonCtrl.text) ??
          VenueConfig.sampleCampus(destinationNodeId: _wayfindingDestinationId);
      final updated = parsed.copyWith(
        destinationNodeId: _wayfindingDestinationId,
      );
      finalBody = jsonEncode(updated.toJson());
    } else if (_selectedType == 'dynamic') {
      final urlText = _urlCtrl.text.trim();
      final htmlText = _htmlCtrl.text.trim();
      final badgeText = _badgeCtrl.text.trim();
      final payload = <String, dynamic>{
        'kind': _dynamicKind,
        'theme': _selectedTheme.toJson(),
        if (badgeText.isNotEmpty) 'badge': badgeText.toUpperCase(),
        'description': _descCtrl.text.trim(),
        if (_dynamicKind == 'model3d' && urlText.isNotEmpty)
          'model3dUrl': urlText
        else if (urlText.isNotEmpty)
          'url': urlText,
        if (htmlText.isNotEmpty) 'html': htmlText,
        if (_actionType != 'none')
          'action': {
            'type': _actionType,
            'label': _actionType == 'toggle_flashlight'
                ? 'Turn On Flashlight'
                : 'Send Crowd Pulse',
            'icon': _actionType == 'toggle_flashlight'
                ? 'flash_on'
                : 'vibration',
          },
      };
      finalBody = jsonEncode(payload);
    } else {
      final parts = <String>[_selectedTheme.toHeaderLine()];
      if (_selectedType == 'schedule') {
        if (_wifiCtrl.text.trim().isNotEmpty) {
          parts.add('Wi-Fi: ${_wifiCtrl.text.trim()}');
        }
        if (_passCtrl.text.trim().isNotEmpty) {
          parts.add('Pass: ${_passCtrl.text.trim()}');
        }
        if (_nextRoomCtrl.text.trim().isNotEmpty) {
          parts.add('Next Room: ${_nextRoomCtrl.text.trim()}');
        }
        if (_nextCodeCtrl.text.trim().isNotEmpty) {
          parts.add('Next Code: ${_nextCodeCtrl.text.trim()}');
        }
        if (_nextWifiCtrl.text.trim().isNotEmpty) {
          parts.add('Next Wi-Fi: ${_nextWifiCtrl.text.trim()}');
        }
        if (_nextPassCtrl.text.trim().isNotEmpty) {
          parts.add('Next Pass: ${_nextPassCtrl.text.trim()}');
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
              if (widget.existing == null && widget.hostToken != null) ...[
                const SizedBox(height: 14),
                _PillSelector(
                  items: const [
                    ('manual', 'Design It Yourself'),
                    ('ai', 'Make It with AI'),
                  ],
                  selected: _builderMode,
                  onSelect: (v) => setState(() => _builderMode = v),
                ),
              ],
              const SizedBox(height: 16),
              if (_builderMode == 'ai') ...[
                _GlassInput(
                  label: 'DESCRIBE YOUR SCENE OR GAME',
                  controller: _aiPromptCtrl,
                  hint:
                      'e.g. Concert hype screen with a glowing Flash button, or NVIDIA 3D showcase',
                  maxLines: 3,
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final sample in const [
                      'Concert hype screen with flashlight button',
                      'NVIDIA green 3D GPU showcase',
                      'Neon crowd tap speed mini game',
                    ])
                      ActionChip(
                        backgroundColor: Colors.white.withValues(alpha: 0.08),
                        side: BorderSide(
                          color: Colors.white.withValues(alpha: 0.16),
                        ),
                        label: Text(
                          sample,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                          ),
                        ),
                        onPressed: () =>
                            setState(() => _aiPromptCtrl.text = sample),
                      ),
                  ],
                ),
                if (_aiError != null) ...[
                  const SizedBox(height: 10),
                  Text(
                    _aiError!,
                    style: const TextStyle(
                      color: Colors.redAccent,
                      fontSize: 12.5,
                    ),
                  ),
                ],
                const SizedBox(height: 18),
                FilledButton.icon(
                  onPressed: _generatingAi ? null : _generateWithAi,
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFF7B61FF),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  icon: _generatingAi
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.auto_awesome_rounded),
                  label: Text(
                    _generatingAi ? 'Generating Scene...' : 'Generate with AI',
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                ),
              ] else ...[
                _PillSelector(
                  items: const [
                    ('welcome', 'Info'),
                    ('schedule', 'Schedule'),
                    ('alert', 'Notice'),
                    ('wayfinding', 'Wayfinding'),
                    ('dynamic', 'Custom / 3D / HTML'),
                  ],
                  selected: _selectedType,
                  onSelect: (v) => setState(() {
                    _selectedType = v;
                    if (v == 'wayfinding' && _titleCtrl.text.trim().isEmpty) {
                      _titleCtrl.text = 'Venue Directions';
                    }
                  }),
                ),
                const SizedBox(height: 18),
                _GlassInput(
                  label: 'HEADLINE',
                  controller: _titleCtrl,
                  hint: 'e.g. Main Hall, Floor 2',
                ),
                const SizedBox(height: 16),
                _buildThemeAndFontSection(),
                const SizedBox(height: 16),
                if (_selectedType == 'wayfinding') ...[
                  Builder(
                    builder: (context) {
                      final parsed =
                          VenueConfig.tryParse(_venueJsonCtrl.text) ??
                          VenueConfig.sampleCampus();
                      final rooms = parsed.roomNodes;
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            'DESTINATION ROOM',
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.55),
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 1.0,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: rooms.map((room) {
                              final selected =
                                  room.id == _wayfindingDestinationId;
                              return ChoiceChip(
                                label: Text(
                                  'Floor ${room.floor}: ${room.label}',
                                ),
                                selected: selected,
                                onSelected: (_) => setState(
                                  () => _wayfindingDestinationId = room.id,
                                ),
                                selectedColor: const Color(0xFF5EEAD4),
                                labelStyle: TextStyle(
                                  color: selected ? Colors.black : Colors.white,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 12,
                                ),
                                backgroundColor: Colors.white.withValues(
                                  alpha: 0.08,
                                ),
                              );
                            }).toList(),
                          ),
                          const SizedBox(height: 14),
                          _GlassInput(
                            label: 'VENUE GRAPH JSON (DYNAMIC FLOORS & NODES)',
                            controller: _venueJsonCtrl,
                            hint:
                                'Paste venue JSON with outdoorMap, floors, nodes, edges',
                            maxLines: 6,
                          ),
                          const SizedBox(height: 8),
                          Align(
                            alignment: Alignment.centerLeft,
                            child: TextButton.icon(
                              onPressed: () {
                                final sample = VenueConfig.sampleCampus();
                                setState(() {
                                  _venueJsonCtrl.text = sample.toPrettyJson();
                                  _wayfindingDestinationId =
                                      sample.destinationNodeId;
                                });
                              },
                              icon: const Icon(Icons.restore_rounded, size: 16),
                              label: const Text('Reset to Sample Campus'),
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                ] else if (_selectedType == 'dynamic') ...[
                  _PillSelector(
                    items: const [
                      ('custom', 'Themed'),
                      ('model3d', '3D Model'),
                      ('mini_app', 'HTML / Game'),
                      ('video', 'Embed URL'),
                    ],
                    selected: _dynamicKind,
                    onSelect: (v) => setState(() => _dynamicKind = v),
                  ),
                  const SizedBox(height: 14),
                  _GlassInput(
                    label: 'BADGE LABEL (OPTIONAL)',
                    controller: _badgeCtrl,
                    hint: 'e.g. NVIDIA TECH TALK, CONCERT MODE',
                  ),
                  const SizedBox(height: 14),
                  if (_dynamicKind == 'model3d' ||
                      _dynamicKind == 'video' ||
                      _dynamicKind == 'mini_app') ...[
                    _GlassInput(
                      label: _dynamicKind == 'model3d'
                          ? '3D MODEL URL (.GLB / .GLTF)'
                          : 'EXTERNAL URL (OPTIONAL)',
                      controller: _urlCtrl,
                      hint: _dynamicKind == 'model3d'
                          ? 'https://modelviewer.dev/shared-assets/models/Astronaut.glb'
                          : 'https://...',
                    ),
                    const SizedBox(height: 14),
                  ],
                  if (_dynamicKind == 'mini_app' ||
                      _dynamicKind == 'custom') ...[
                    _GlassInput(
                      label: 'HTML / JS GAME OR WIDGET CODE (OPTIONAL)',
                      controller: _htmlCtrl,
                      hint: '<!DOCTYPE html><html>...</html>',
                      maxLines: 4,
                    ),
                    const SizedBox(height: 14),
                  ],
                  _GlassInput(
                    label: 'DESCRIPTION / INSTRUCTIONS',
                    controller: _descCtrl,
                    hint: 'Short note shown on attendees\' screens',
                    maxLines: 2,
                  ),
                  const SizedBox(height: 14),
                  Text(
                    'HARDWARE / INTERACTION BUTTON',
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.55),
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.0,
                    ),
                  ),
                  const SizedBox(height: 8),
                  _PillSelector(
                    items: const [
                      ('none', 'None'),
                      ('toggle_flashlight', 'Flashlight'),
                      ('vibrate_pulse', 'Haptic Pulse'),
                    ],
                    selected: _actionType,
                    onSelect: (v) => setState(() => _actionType = v),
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
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: _GlassInput(
                            label: 'NEXT ROOM (OPTIONAL)',
                            controller: _nextRoomCtrl,
                            hint: 'Quiz Lab',
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _GlassInput(
                            label: 'NEXT CODE',
                            controller: _nextCodeCtrl,
                            hint: '7312',
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: _GlassInput(
                            label: 'NEXT WI-FI',
                            controller: _nextWifiCtrl,
                            hint: 'QuizRoom_5G',
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _GlassInput(
                            label: 'NEXT PASS',
                            controller: _nextPassCtrl,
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
                        _selectedType == 'schedule'
                            ? 'Add Time Slot'
                            : 'Add Row',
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
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildThemeAndFontSection() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        gradient: _selectedTheme.gradient,
        border: Border.all(
          color: _selectedTheme.accent.withValues(alpha: 0.45),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'THEME & COLORS',
            style: TextStyle(
              color: _selectedTheme.foreground.withValues(alpha: 0.72),
              fontSize: 11,
              fontWeight: FontWeight.w800,
              letterSpacing: 1.0,
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: SceneThemeSpec.presets.map((preset) {
              final selected = _selectedTheme.name == preset.name;
              return ChoiceChip(
                selected: selected,
                selectedColor: preset.accent.withValues(alpha: 0.3),
                backgroundColor: Colors.black.withValues(alpha: 0.28),
                side: BorderSide(
                  color: selected
                      ? preset.accent
                      : Colors.white.withValues(alpha: 0.2),
                ),
                avatar: CircleAvatar(
                  backgroundColor: preset.accent,
                  radius: 8,
                ),
                label: Text(
                  preset.name,
                  style: const TextStyle(color: Colors.white, fontSize: 12),
                ),
                onSelected: (_) => setState(
                  () => _selectedTheme = preset.copyWith(
                    fontStyle: _selectedTheme.fontStyle,
                  ),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 12),
          Text(
            'BACKGROUND & ACCENT',
            style: TextStyle(
              color: _selectedTheme.foreground.withValues(alpha: 0.7),
              fontSize: 10.5,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.9,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              ...SceneThemeSpec.customBgSwatches.map((color) {
                final isSelected = _selectedTheme.bg1 == color;
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: GestureDetector(
                    onTap: () {
                      final bg2 = color.computeLuminance() > 0.45
                          ? const Color(0xFFE3E7F2)
                          : Color.lerp(color, _selectedTheme.accent, 0.24)!;
                      setState(
                        () => _selectedTheme = _selectedTheme.copyWith(
                          name: 'Custom',
                          bg1: color,
                          bg2: bg2,
                        ),
                      );
                    },
                    child: Container(
                      width: 24,
                      height: 24,
                      decoration: BoxDecoration(
                        color: color,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: isSelected
                              ? Colors.white
                              : Colors.white.withValues(alpha: 0.3),
                          width: isSelected ? 2.5 : 1,
                        ),
                      ),
                    ),
                  ),
                );
              }),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              ...SceneThemeSpec.customAccentSwatches.map((color) {
                final isSelected = _selectedTheme.accent == color;
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: GestureDetector(
                    onTap: () => setState(
                      () => _selectedTheme = _selectedTheme.copyWith(
                        name: 'Custom',
                        accent: color,
                      ),
                    ),
                    child: Container(
                      width: 24,
                      height: 24,
                      decoration: BoxDecoration(
                        color: color,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: isSelected
                              ? Colors.white
                              : Colors.white.withValues(alpha: 0.3),
                          width: isSelected ? 2.5 : 1,
                        ),
                      ),
                    ),
                  ),
                );
              }),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            'FONT STYLE',
            style: TextStyle(
              color: _selectedTheme.foreground.withValues(alpha: 0.7),
              fontSize: 10.5,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.9,
            ),
          ),
          const SizedBox(height: 8),
          _PillSelector(
            items: SceneThemeSpec.fontOptions,
            selected: _selectedTheme.fontStyle,
            onSelect: (font) => setState(
              () => _selectedTheme = _selectedTheme.copyWith(fontStyle: font),
            ),
          ),
        ],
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
