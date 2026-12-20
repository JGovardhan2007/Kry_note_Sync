import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:keynote_client/keynote_client.dart';

import '../client.dart';
import '../core/html_file_picker.dart';
import '../core/scene_theme_spec.dart';
import '../core/sync_theme.dart';
import '../core/wayfinding/guided_wayfinding.dart';
import '../core/wayfinding/venue_graph.dart';
import 'animated_sync_background.dart';
import 'scene_view.dart';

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
  late List<GuidedWayfindingStep> _guidedSteps;
  int _activeGuidedStepIdx = 0;
  late final TextEditingController _stepTitleCtrl;
  late final TextEditingController _stepInstructionCtrl;
  late final TextEditingController _stepImageCtrl;
  late final TextEditingController _stepHtmlCtrl;
  late final TextEditingController _stepButtonCtrl;
  late final TextEditingController _destMsgCtrl;
  SceneThemeSpec _selectedTheme = SceneThemeSpec.presets.first;
  bool _designExpanded = false;
  String _wayfindingHtml = '';
  String _wayfindingHtmlName = '';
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
    final existingGuided = existing != null
        ? GuidedWayfindingPlan.tryParse(existing.body)
        : null;
    final initialGuided = existingGuided ?? GuidedWayfindingPlan.sample();
    _guidedSteps = List<GuidedWayfindingStep>.from(initialGuided.steps);
    _destMsgCtrl = TextEditingController(
      text: initialGuided.destinationMessage,
    );
    _stepTitleCtrl = TextEditingController();
    _stepInstructionCtrl = TextEditingController();
    _stepImageCtrl = TextEditingController();
    _stepHtmlCtrl = TextEditingController();
    _stepButtonCtrl = TextEditingController();
    _loadGuidedStepIntoCtrls(0);

    if (existing != null) {
      final parsedTheme = SceneThemeSpec.tryParseFromSceneBody(existing.body);
      if (parsedTheme != null) _selectedTheme = parsedTheme;
      if (_selectedType == 'wayfinding') {
        try {
          final decoded = jsonDecode(existing.body);
          if (decoded is Map<String, dynamic> && decoded['html'] is String) {
            _wayfindingHtml = decoded['html'] as String;
            _wayfindingHtmlName = (decoded['fileName'] ?? 'navigation.html')
                .toString();
          }
        } catch (_) {
          if (existing.body.trimLeft().startsWith('<')) {
            _wayfindingHtml = existing.body;
            _wayfindingHtmlName = 'navigation.html';
          }
        }
        if (_wayfindingHtml.isEmpty && existingGuided != null) {
          for (final s in existingGuided.steps) {
            if (s.htmlCode.trim().isNotEmpty) {
              _wayfindingHtml = s.htmlCode;
              _wayfindingHtmlName = 'navigation.html';
              break;
            }
          }
        }
        final parsed = VenueConfig.tryParse(existing.body);
        if (parsed != null) {
          _venueJsonCtrl.text = parsed.toPrettyJson();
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
    _stepHtmlCtrl.dispose();
    _stepButtonCtrl.dispose();
    _destMsgCtrl.dispose();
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
    _stepHtmlCtrl.text = s.htmlCode;
    _stepButtonCtrl.text = s.buttonLabel;
  }

  Scene _buildDraftScene() {
    late String finalBody;
    if (_selectedType == 'wayfinding') {
      finalBody = jsonEncode({
        'mode': 'html',
        if (_wayfindingHtmlName.isNotEmpty) 'fileName': _wayfindingHtmlName,
        'html': _wayfindingHtml,
      });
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

    return Scene(
      id: widget.existing?.id,
      roomId: widget.roomId,
      type: _selectedType,
      title: safeTitle,
      body: finalBody,
      sortOrder: widget.existing?.sortOrder ?? widget.nextSortOrder,
    );
  }

  void _saveAndClose() {
    Navigator.pop(context, _buildDraftScene());
  }

  void _openFullPagePreview() {
    final draftScene = _buildDraftScene();
    final customTheme = SceneThemeSpec.tryParseFromSceneBody(draftScene.body);
    final accent = customTheme?.accent ?? const Color(0xFF7B61FF);

    Navigator.of(context).push(
      MaterialPageRoute<void>(
        fullscreenDialog: true,
        builder: (previewContext) {
          return Scaffold(
            backgroundColor: SyncTheme.obsidian,
            body: AnimatedSyncBackground(
              baseColor: Colors.transparent,
              primaryGlow: accent.withValues(alpha: 0.35),
              secondaryGlow: accent.withValues(alpha: 0.25),
              showHairlines: false,
              child: Container(
                decoration: BoxDecoration(
                  gradient:
                      customTheme?.gradient ??
                      SyncTheme.sceneGradient(draftScene.type),
                ),
                child: SafeArea(
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 520),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 22,
                          vertical: 16,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 5,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.white.withValues(alpha: 0.12),
                                    borderRadius: BorderRadius.circular(999),
                                    border: Border.all(
                                      color: accent.withValues(alpha: 0.5),
                                    ),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        Icons.visibility_rounded,
                                        size: 13,
                                        color: accent,
                                      ),
                                      const SizedBox(width: 6),
                                      const Text(
                                        'FULL-PAGE PREVIEW',
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontSize: 10.5,
                                          fontWeight: FontWeight.w800,
                                          letterSpacing: 0.8,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    widget.roomTitle,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      color: Colors.white.withValues(
                                        alpha: 0.7,
                                      ),
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                                FilledButton.icon(
                                  onPressed: () =>
                                      Navigator.pop(previewContext),
                                  style: FilledButton.styleFrom(
                                    backgroundColor: Colors.white.withValues(
                                      alpha: 0.14,
                                    ),
                                    foregroundColor: Colors.white,
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 8,
                                    ),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(999),
                                    ),
                                  ),
                                  icon: const Icon(
                                    Icons.close_rounded,
                                    size: 16,
                                  ),
                                  label: const Text(
                                    'Close',
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 18),
                            Expanded(
                              child:
                                  (draftScene.type == 'wayfinding' ||
                                      (draftScene.type == 'dynamic' &&
                                          _htmlCtrl.text.trim().isNotEmpty &&
                                          _dynamicKind != 'model3d'))
                                  ? SceneView(scene: draftScene)
                                  : SingleChildScrollView(
                                      child: SceneView(scene: draftScene),
                                    ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          );
        },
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
                  if (_builderMode == 'manual')
                    Padding(
                      padding: const EdgeInsets.only(right: 6),
                      child: OutlinedButton.icon(
                        onPressed: _openFullPagePreview,
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.white,
                          side: BorderSide(
                            color: _selectedTheme.accent.withValues(alpha: 0.7),
                          ),
                          backgroundColor: _selectedTheme.accent.withValues(
                            alpha: 0.14,
                          ),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(999),
                          ),
                        ),
                        icon: const Icon(Icons.visibility_rounded, size: 16),
                        label: const Text(
                          'Preview',
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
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
                  _buildWayfindingHtmlUploadSection(),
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

  Future<void> _pickWayfindingHtmlFile() async {
    final picked = await pickHtmlFile();
    if (!mounted || picked == null) return;
    setState(() {
      _wayfindingHtmlName = picked.fileName;
      _wayfindingHtml = picked.content;
    });
  }

  Widget _buildWayfindingHtmlUploadSection() {
    final hasFile = _wayfindingHtml.trim().isNotEmpty;
    final kb = (_wayfindingHtml.length / 1024).toStringAsFixed(1);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: hasFile
              ? const Color(0xFF5EEAD4).withValues(alpha: 0.5)
              : Colors.white.withValues(alpha: 0.14),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(
                hasFile ? Icons.check_circle_rounded : Icons.html_rounded,
                color: hasFile ? const Color(0xFF5EEAD4) : Colors.white70,
                size: 22,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      hasFile
                          ? (_wayfindingHtmlName.isEmpty
                                ? 'navigation.html'
                                : _wayfindingHtmlName)
                          : 'HTML Navigation Page',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      hasFile
                          ? '$kb KB loaded • Renders full-page for attendees'
                          : 'Upload a self-contained .html file to display full-page.',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.65),
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          FilledButton.icon(
            onPressed: _pickWayfindingHtmlFile,
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFF5EEAD4),
              foregroundColor: Colors.black,
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            icon: const Icon(Icons.upload_file_rounded, size: 18),
            label: Text(
              hasFile ? 'Replace HTML File' : 'Upload HTML File',
              style: const TextStyle(fontWeight: FontWeight.w800),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildThemeAndFontSection() {
    final fontLabel = SceneThemeSpec.fontOptions
        .firstWhere(
          (opt) => opt.$1 == _selectedTheme.fontStyle,
          orElse: () => SceneThemeSpec.fontOptions.first,
        )
        .$2;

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
          InkWell(
            borderRadius: BorderRadius.circular(10),
            onTap: () => setState(() => _designExpanded = !_designExpanded),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 2),
              child: Row(
                children: [
                  Container(
                    width: 10,
                    height: 10,
                    decoration: BoxDecoration(
                      color: _selectedTheme.accent,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'THEME & DESIGN',
                    style: TextStyle(
                      color: _selectedTheme.foreground.withValues(alpha: 0.8),
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.0,
                    ),
                  ),
                  const Spacer(),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.25),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      '${_selectedTheme.name} • $fontLabel',
                      style: TextStyle(
                        color: _selectedTheme.foreground.withValues(
                          alpha: 0.85,
                        ),
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Icon(
                    _designExpanded
                        ? Icons.keyboard_arrow_up_rounded
                        : Icons.keyboard_arrow_down_rounded,
                    color: _selectedTheme.foreground.withValues(alpha: 0.8),
                    size: 20,
                  ),
                ],
              ),
            ),
          ),
          if (_designExpanded) ...[
            const SizedBox(height: 12),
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
