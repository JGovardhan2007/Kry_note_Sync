import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:keynote_client/keynote_client.dart';

import '../client.dart';
import '../core/scene_theme_spec.dart';
import '../core/wayfinding/guided_wayfinding.dart';
import '../core/wayfinding/venue_graph.dart';
import 'wayfinding_view.dart';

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
  String _wayfindingMode = 'guided'; // 'guided' | 'graph'
  late List<GuidedWayfindingStep> _guidedSteps;
  int _activeGuidedStepIdx = 0;
  late final TextEditingController _stepTitleCtrl;
  late final TextEditingController _stepInstructionCtrl;
  late final TextEditingController _stepImageCtrl;
  late final TextEditingController _stepButtonCtrl;
  late final TextEditingController _destMsgCtrl;
  late final TextEditingController _startPointCtrl;
  late final TextEditingController _endPointCtrl;
  bool _generating3dMap = false;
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
    final existingGuided = existing != null
        ? GuidedWayfindingPlan.tryParse(existing.body)
        : null;
    if (existing != null &&
        existing.type == 'wayfinding' &&
        existingGuided == null) {
      _wayfindingMode = 'graph';
    }
    final initialGuided = existingGuided ?? GuidedWayfindingPlan.sample();
    _guidedSteps = List<GuidedWayfindingStep>.from(initialGuided.steps);
    _destMsgCtrl = TextEditingController(
      text: initialGuided.destinationMessage,
    );
    _stepTitleCtrl = TextEditingController();
    _stepInstructionCtrl = TextEditingController();
    _stepImageCtrl = TextEditingController();
    _stepButtonCtrl = TextEditingController();
    _startPointCtrl = TextEditingController(text: 'Main Entrance');
    _endPointCtrl = TextEditingController(text: 'Auditorium');
    _loadGuidedStepIntoCtrls(0);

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
    _stepTitleCtrl.dispose();
    _stepInstructionCtrl.dispose();
    _stepImageCtrl.dispose();
    _stepButtonCtrl.dispose();
    _destMsgCtrl.dispose();
    _startPointCtrl.dispose();
    _endPointCtrl.dispose();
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

  Future<void> _generate3dBuildingsFromImage() async {
    if (widget.hostToken == null) return;
    setState(() => _generating3dMap = true);
    try {
      final rawJson = await client.room.generate3dMapFromImage(
        widget.roomId,
        widget.hostToken!,
        _stepImageCtrl.text.trim(),
        _startPointCtrl.text.trim(),
        _endPointCtrl.text.trim(),
      );
      final decoded = jsonDecode(rawJson) as Map<String, dynamic>;
      final rawBlds = (decoded['buildings'] as List<dynamic>?) ?? const [];
      final rawRoute = (decoded['route'] as List<dynamic>?) ?? const [];
      final buildings = rawBlds
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
      final route = rawRoute
          .whereType<Map>()
          .map((e) => PathPoint.fromJson(Map<String, dynamic>.from(e)))
          .toList();
      if (mounted) {
        setState(() {
          final cur = _guidedSteps[_activeGuidedStepIdx];
          _guidedSteps[_activeGuidedStepIdx] = cur.copyWith(
            buildings: buildings,
            points: route.isNotEmpty ? route : cur.points,
          );
          _generating3dMap = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _generating3dMap = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('3D generation failed: $e')),
        );
      }
    }
  }

  Future<void> _pickStepImage() async {
    try {
      final picked = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        maxWidth: 800,
        maxHeight: 800,
        imageQuality: 65,
      );
      if (picked == null) return;
      final bytes = await picked.readAsBytes();
      final mime = picked.name.toLowerCase().endsWith('.png')
          ? 'image/png'
          : 'image/jpeg';
      final dataUri = 'data:$mime;base64,${base64Encode(bytes)}';
      if (mounted) {
        setState(() {
          _stepImageCtrl.text = dataUri;
          _commitCurrentGuidedStep();
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not pick image: $e')),
        );
      }
    }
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

  void _loadGuidedStepIntoCtrls(int idx) {
    _activeGuidedStepIdx = idx.clamp(0, _guidedSteps.length - 1);
    final s = _guidedSteps[_activeGuidedStepIdx];
    _stepTitleCtrl.text = s.title;
    _stepInstructionCtrl.text = s.instruction;
    _stepImageCtrl.text = s.imageUrl;
    _stepButtonCtrl.text = s.buttonLabel;
  }

  void _commitCurrentGuidedStep() {
    if (_guidedSteps.isEmpty) return;
    final cur = _guidedSteps[_activeGuidedStepIdx];
    _guidedSteps[_activeGuidedStepIdx] = cur.copyWith(
      title: _stepTitleCtrl.text.trim().isEmpty
          ? 'Nav ${_activeGuidedStepIdx + 1}'
          : _stepTitleCtrl.text.trim(),
      instruction: _stepInstructionCtrl.text.trim(),
      imageUrl: _stepImageCtrl.text.trim(),
      buttonLabel: _stepButtonCtrl.text.trim().isEmpty
          ? 'Reached'
          : _stepButtonCtrl.text.trim(),
    );
  }

  void _saveAndClose() {
    late String finalBody;
    if (_selectedType == 'wayfinding') {
      if (_wayfindingMode == 'guided') {
        _commitCurrentGuidedStep();
        finalBody = GuidedWayfindingPlan(
          steps: _guidedSteps,
          destinationMessage: _destMsgCtrl.text.trim().isEmpty
              ? 'Reached the destination!'
              : _destMsgCtrl.text.trim(),
        ).toPrettyJson();
      } else {
        final parsed =
            VenueConfig.tryParse(_venueJsonCtrl.text) ??
            VenueConfig.sampleCampus(
              destinationNodeId: _wayfindingDestinationId,
            );
        final updated = parsed.copyWith(
          destinationNodeId: _wayfindingDestinationId,
        );
        finalBody = jsonEncode(updated.toJson());
      }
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

    final safeTitle = _titleCtrl.text.trim().isEmpty
        ? (_selectedType == 'wayfinding'
              ? 'Venue Directions'
              : 'Untitled Scene')
        : _titleCtrl.text.trim();

    Navigator.pop(
      context,
      Scene(
        id: widget.existing?.id,
        roomId: widget.roomId,
        type: _selectedType,
        title: safeTitle,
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
                _buildLiveScenePreview(),
                const SizedBox(height: 16),
                _PillSelector(
                  scrollable: true,
                  items: const [
                    ('welcome', 'Info'),
                    ('schedule', 'Schedule'),
                    ('alert', 'Notice'),
                    ('wayfinding', 'Wayfinding'),
                    ('dynamic', 'Custom'),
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
                  onChanged: (_) => setState(() {}),
                ),
                const SizedBox(height: 16),
                _buildThemeAndFontSection(),
                const SizedBox(height: 16),
                if (_selectedType == 'wayfinding') ...[
                  _PillSelector(
                    items: const [
                      ('guided', 'Draw Path (2.5D)'),
                      ('graph', 'Graph JSON'),
                    ],
                    selected: _wayfindingMode,
                    onSelect: (v) => setState(() => _wayfindingMode = v),
                  ),
                  const SizedBox(height: 14),
                  if (_wayfindingMode == 'guided') ...[
                    _buildGuidedWayfindingEditor(),
                  ] else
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
                                    color: selected
                                        ? Colors.black
                                        : Colors.white,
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
                              label:
                                  'VENUE GRAPH JSON (DYNAMIC FLOORS & NODES)',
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
                                icon: const Icon(
                                  Icons.restore_rounded,
                                  size: 16,
                                ),
                                label: const Text('Reset to Sample Campus'),
                              ),
                            ),
                          ],
                        );
                      },
                    ),
                ] else if (_selectedType == 'dynamic') ...[
                  _GlassInput(
                    label: 'BADGE LABEL (OPTIONAL)',
                    controller: _badgeCtrl,
                    hint: 'e.g. NVIDIA TECH TALK, CONCERT MODE',
                  ),
                  const SizedBox(height: 14),
                  _GlassInput(
                    label: 'HTML / 3D / GAME CODE (OPTIONAL)',
                    controller: _htmlCtrl,
                    hint:
                        'Paste HTML, <model-viewer> 3D snippet, or JS mini-game',
                    maxLines: 5,
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      ActionChip(
                        backgroundColor: Colors.white.withValues(alpha: 0.08),
                        side: BorderSide(
                          color: Colors.white.withValues(alpha: 0.16),
                        ),
                        label: const Text(
                          'Insert 3D Model HTML',
                          style: TextStyle(color: Colors.white, fontSize: 12),
                        ),
                        onPressed: () {
                          setState(() {
                            _dynamicKind = 'custom';
                            _htmlCtrl.text = '''
<!DOCTYPE html>
<html>
<head>
  <meta name="viewport" content="width=device-width,initial-scale=1">
  <script type="module" src="https://ajax.googleapis.com/ajax/libs/model-viewer/3.5.0/model-viewer.min.js"></script>
  <style>html,body,model-viewer{margin:0;width:100%;height:100%;background:transparent;}</style>
</head>
<body>
  <model-viewer src="https://modelviewer.dev/shared-assets/models/Astronaut.glb" auto-rotate camera-controls></model-viewer>
</body>
</html>''';
                          });
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  _GlassInput(
                    label: 'DESCRIPTION / INSTRUCTIONS',
                    controller: _descCtrl,
                    hint: 'Short note shown on attendees\' screens',
                    maxLines: 2,
                  ),
                  const SizedBox(height: 14),
                  Text(
                    'HARDWARE ACTION BUTTON',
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

  Widget _buildGuidedWayfindingEditor() {
    final activeStep = _guidedSteps[_activeGuidedStepIdx];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            ...List.generate(_guidedSteps.length, (i) {
              final selected = i == _activeGuidedStepIdx;
              return ChoiceChip(
                selected: selected,
                label: Text('Nav ${i + 1}'),
                selectedColor: const Color(0xFF5EEAD4),
                backgroundColor: Colors.white.withValues(alpha: 0.08),
                labelStyle: TextStyle(
                  color: selected ? Colors.black : Colors.white,
                  fontWeight: FontWeight.w700,
                  fontSize: 12,
                ),
                onSelected: (_) {
                  setState(() {
                    _commitCurrentGuidedStep();
                    _loadGuidedStepIntoCtrls(i);
                  });
                },
              );
            }),
            ActionChip(
              backgroundColor: Colors.white.withValues(alpha: 0.08),
              side: BorderSide(color: Colors.white.withValues(alpha: 0.16)),
              label: const Text(
                '+ Add Step',
                style: TextStyle(color: Colors.white, fontSize: 12),
              ),
              onPressed: () {
                setState(() {
                  _commitCurrentGuidedStep();
                  _guidedSteps.add(
                    GuidedWayfindingStep(
                      title: 'Nav ${_guidedSteps.length + 1} • Next Floor',
                      instruction: 'Follow the path to the next checkpoint.',
                      buttonLabel: 'Next Step',
                    ),
                  );
                  _loadGuidedStepIntoCtrls(_guidedSteps.length - 1);
                });
              },
            ),
          ],
        ),
        const SizedBox(height: 12),
        _GlassInput(
          label: 'STEP TITLE',
          controller: _stepTitleCtrl,
          hint: 'e.g. Nav 1 • Campus Top View',
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: FilledButton.icon(
                onPressed: _pickStepImage,
                style: FilledButton.styleFrom(
                  backgroundColor: Colors.white.withValues(alpha: 0.12),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                icon: const Icon(Icons.upload_file_rounded, size: 18),
                label: Text(
                  _stepImageCtrl.text.trim().isNotEmpty
                      ? 'Replace Map / Floor Plan Image'
                      : 'Upload Map / Floor Plan Image',
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            ),
            if (_stepImageCtrl.text.trim().isNotEmpty) ...[
              const SizedBox(width: 8),
              IconButton(
                tooltip: 'Remove Image',
                onPressed: () {
                  setState(() {
                    _stepImageCtrl.clear();
                    _commitCurrentGuidedStep();
                  });
                },
                icon: const Icon(
                  Icons.delete_outline_rounded,
                  color: Colors.redAccent,
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: 8),
        _GlassInput(
          label: 'OR PASTE IMAGE URL (OPTIONAL)',
          controller: _stepImageCtrl,
          hint: 'https://... (leave blank if uploaded above)',
          onChanged: (_) => setState(() {}),
        ),
        if (widget.hostToken != null) ...[
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _GlassInput(
                  label: 'START POINT',
                  controller: _startPointCtrl,
                  hint: 'Main Gate',
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _GlassInput(
                  label: 'END POINT',
                  controller: _endPointCtrl,
                  hint: 'Auditorium',
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          FilledButton.icon(
            onPressed: _generating3dMap ? null : _generate3dBuildingsFromImage,
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFF7B61FF),
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            icon: _generating3dMap
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Icon(Icons.view_in_ar_rounded, size: 18),
            label: Text(
              _generating3dMap
                  ? 'Extruding 3D Buildings...'
                  : activeStep.buildings.isNotEmpty
                  ? '3D Ready (${activeStep.buildings.length} buildings) • Rebuild'
                  : 'Generate 3D Buildings & Arrows (AI)',
              style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13),
            ),
          ),
        ],
        const SizedBox(height: 10),
        Text(
          'TAP ON MAP TO DRAW PATH (${activeStep.points.length} points)',
          style: TextStyle(
            color: Colors.white.withValues(alpha: 0.6),
            fontSize: 11,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.9,
          ),
        ),
        const SizedBox(height: 6),
        LayoutBuilder(
          builder: (context, constraints) {
            final width = constraints.maxWidth;
            const height = 220.0;
            return GestureDetector(
              onTapDown: (details) {
                final dx = (details.localPosition.dx / width).clamp(0.03, 0.97);
                final dy = (details.localPosition.dy / height).clamp(
                  0.03,
                  0.97,
                );
                setState(() {
                  _commitCurrentGuidedStep();
                  final updatedPts = [...activeStep.points, PathPoint(dx, dy)];
                  _guidedSteps[_activeGuidedStepIdx] =
                      _guidedSteps[_activeGuidedStepIdx].copyWith(
                        points: updatedPts,
                      );
                });
              },
              child: Container(
                height: height,
                decoration: BoxDecoration(
                  color: const Color(0xFF131A2C),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: const Color(0xFF5EEAD4).withValues(alpha: 0.45),
                  ),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(14),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      if (_stepImageCtrl.text.trim().isNotEmpty)
                        buildWayfindingMapImage(_stepImageCtrl.text),
                      CustomPaint(
                        painter: _DrawPathPreviewPainter(
                          points: activeStep.points,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
        const SizedBox(height: 6),
        Row(
          children: [
            TextButton.icon(
              onPressed: activeStep.points.isEmpty
                  ? null
                  : () {
                      setState(() {
                        final pts = [...activeStep.points]..removeLast();
                        _guidedSteps[_activeGuidedStepIdx] = activeStep
                            .copyWith(points: pts);
                      });
                    },
              icon: const Icon(Icons.undo_rounded, size: 16),
              label: const Text('Undo Point'),
            ),
            TextButton.icon(
              onPressed: activeStep.points.isEmpty
                  ? null
                  : () {
                      setState(() {
                        _guidedSteps[_activeGuidedStepIdx] = activeStep
                            .copyWith(points: const []);
                      });
                    },
              icon: const Icon(Icons.clear_rounded, size: 16),
              label: const Text('Clear'),
            ),
            if (_guidedSteps.length > 1) ...[
              const Spacer(),
              TextButton(
                onPressed: () {
                  setState(() {
                    _guidedSteps.removeAt(_activeGuidedStepIdx);
                    _loadGuidedStepIntoCtrls(
                      (_activeGuidedStepIdx - 1).clamp(
                        0,
                        _guidedSteps.length - 1,
                      ),
                    );
                  });
                },
                child: const Text(
                  'Remove Step',
                  style: TextStyle(color: Colors.redAccent),
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: 8),
        _GlassInput(
          label: 'INSTRUCTION FOR ATTENDEES',
          controller: _stepInstructionCtrl,
          hint: 'e.g. Go to the 2nd floor via the lift',
          maxLines: 2,
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: _GlassInput(
                label: 'BUTTON LABEL',
                controller: _stepButtonCtrl,
                hint: 'Reached / Ready',
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              flex: 2,
              child: _GlassInput(
                label: 'FINAL MESSAGE',
                controller: _destMsgCtrl,
                hint: 'Reached the destination!',
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildLiveScenePreview() {
    final fg = _selectedTheme.foreground;
    final title = _titleCtrl.text.trim().isEmpty
        ? 'Your Scene Headline'
        : _titleCtrl.text.trim();
    final badge = _badgeCtrl.text.trim().isNotEmpty
        ? _badgeCtrl.text.trim().toUpperCase()
        : switch (_selectedType) {
            'schedule' => 'WI-FI & SCHEDULE',
            'alert' => 'NOTICE',
            'wayfinding' => 'WAYFINDING',
            'dynamic' => 'CUSTOM',
            _ => 'ARRIVAL',
          };

    final bodyPreview = _selectedType == 'dynamic'
        ? (_descCtrl.text.trim().isEmpty
              ? 'Live preview of your custom scene theme, colors, and font.'
              : _descCtrl.text.trim())
        : _selectedType == 'wayfinding'
        ? (_stepInstructionCtrl.text.trim().isEmpty
              ? 'Interactive 2.5D/3D step-by-step map navigation.'
              : _stepInstructionCtrl.text.trim())
        : _rows
              .map((r) => [r.$1.text.trim(), r.$2.text.trim()])
              .where((p) => p[0].isNotEmpty || p[1].isNotEmpty)
              .map((p) => p.where((s) => s.isNotEmpty).join(': '))
              .take(2)
              .join(' • ');

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        gradient: _selectedTheme.gradient,
        border: Border.all(
          color: _selectedTheme.accent.withValues(alpha: 0.45),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: _selectedTheme.accent,
                ),
              ),
              const SizedBox(width: 6),
              Text(
                'LIVE PREVIEW • $badge',
                style: _selectedTheme.applyFont(
                  TextStyle(
                    color: fg.withValues(alpha: 0.72),
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.0,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: _selectedTheme.applyFont(
              TextStyle(
                color: fg,
                fontSize: 20,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          if (bodyPreview.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              bodyPreview,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: _selectedTheme.applyFont(
                TextStyle(
                  color: fg.withValues(alpha: 0.78),
                  fontSize: 12.5,
                  height: 1.35,
                ),
              ),
            ),
          ],
          if (_selectedType == 'dynamic' && _actionType != 'none') ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: _selectedTheme.accent,
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                _actionType == 'toggle_flashlight'
                    ? 'Turn On Flashlight'
                    : 'Send Crowd Pulse',
                style: TextStyle(
                  color: _selectedTheme.accent.computeLuminance() > 0.5
                      ? Colors.black
                      : Colors.white,
                  fontSize: 11.5,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ],
        ],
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
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: SceneThemeSpec.fontOptions.map((opt) {
              final selected = _selectedTheme.fontStyle == opt.$1;
              return ChoiceChip(
                selected: selected,
                selectedColor: _selectedTheme.accent.withValues(alpha: 0.3),
                backgroundColor: Colors.black.withValues(alpha: 0.28),
                side: BorderSide(
                  color: selected
                      ? _selectedTheme.accent
                      : Colors.white.withValues(alpha: 0.2),
                ),
                label: Text(
                  opt.$2,
                  style: const TextStyle(color: Colors.white, fontSize: 12),
                ),
                onSelected: (_) => setState(
                  () => _selectedTheme = _selectedTheme.copyWith(
                    fontStyle: opt.$1,
                  ),
                ),
              );
            }).toList(),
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
    this.scrollable = false,
  });

  final List<(String, String)> items;
  final String selected;
  final ValueChanged<String> onSelect;
  final bool scrollable;

  @override
  Widget build(BuildContext context) {
    Widget buildPill((String, String) item) {
      final isSelected = item.$1 == selected;
      final pill = GestureDetector(
        onTap: () => onSelect(item.$1),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: EdgeInsets.symmetric(
            vertical: 10,
            horizontal: scrollable ? 14 : 6,
          ),
          decoration: BoxDecoration(
            color: isSelected
                ? Colors.white
                : Colors.white.withValues(alpha: 0.0),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Text(
            item.$2,
            maxLines: 1,
            softWrap: false,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: isSelected ? Colors.black : Colors.white70,
              fontSize: 13,
              fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
            ),
          ),
        ),
      );
      return scrollable ? pill : Expanded(child: pill);
    }

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: const Color(0xFF181622),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white.withValues(alpha: 0.1)),
      ),
      child: scrollable
          ? SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(children: items.map(buildPill).toList()),
            )
          : Row(children: items.map(buildPill).toList()),
    );
  }
}

class _GlassInput extends StatelessWidget {
  const _GlassInput({
    this.label,
    required this.controller,
    required this.hint,
    this.maxLines = 1,
    this.onChanged,
  });

  final String? label;
  final TextEditingController controller;
  final String hint;
  final int maxLines;
  final ValueChanged<String>? onChanged;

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
            onChanged: onChanged,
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

class _DrawPathPreviewPainter extends CustomPainter {
  const _DrawPathPreviewPainter({required this.points});

  final List<PathPoint> points;

  @override
  void paint(Canvas canvas, Size size) {
    final gridPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.08)
      ..strokeWidth = 1;
    for (var i = 1; i < 6; i++) {
      final x = size.width * (i / 6);
      final y = size.height * (i / 6);
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), gridPaint);
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }

    if (points.isEmpty) return;
    final offsets = points
        .map((p) => Offset(p.x * size.width, p.y * size.height))
        .toList();

    if (offsets.length >= 2) {
      final path = Path()..moveTo(offsets.first.dx, offsets.first.dy);
      for (var i = 1; i < offsets.length; i++) {
        path.lineTo(offsets[i].dx, offsets[i].dy);
      }
      canvas.drawPath(
        path,
        Paint()
          ..color = const Color(0xFF5EEAD4)
          ..strokeWidth = 3.5
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round,
      );
    }

    for (var i = 0; i < offsets.length; i++) {
      final color = i == 0
          ? const Color(0xFF38BDF8)
          : (i == offsets.length - 1
                ? const Color(0xFF4ADE80)
                : const Color(0xFF5EEAD4));
      canvas.drawCircle(offsets[i], 5.5, Paint()..color = color);
    }
  }

  @override
  bool shouldRepaint(covariant _DrawPathPreviewPainter oldDelegate) =>
      oldDelegate.points != points;
}
