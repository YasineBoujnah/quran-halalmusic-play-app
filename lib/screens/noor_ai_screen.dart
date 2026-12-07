import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/theme/app_theme.dart';
import '../models/audio_models.dart';
import '../services/audio_player_service.dart';
import '../services/catalog_provider.dart';
import '../services/noor_ai_service.dart';
import '../widgets/track_tile.dart';
import 'playlist_detail_screen.dart';

/// Smart Islamic mood, topic, and reciter AI recommender screen.
class NoorAiScreen extends StatefulWidget {
  const NoorAiScreen({super.key});

  @override
  State<NoorAiScreen> createState() => _NoorAiScreenState();
}

class _NoorAiScreenState extends State<NoorAiScreen> {
  final TextEditingController _promptController = TextEditingController();
  final NoorAiService _aiService = const NoorAiService();
  AiRecommendationResult? _result;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _runRecommendation('Peace for Anxiety & Stress');
    });
  }

  @override
  void dispose() {
    _promptController.dispose();
    super.dispose();
  }

  void _runRecommendation(String prompt) {
    final surahs = context.read<CatalogProvider>().surahs;
    final res = _aiService.recommend(prompt: prompt, surahs: surahs);
    setState(() {
      _result = res;
    });
  }

  @override
  Widget build(BuildContext context) {
    final player = context.read<AudioPlayerService>();
    final result = _result;

    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color(0xFF142E25),
            AppTheme.background,
            AppTheme.background,
          ],
          stops: [0.0, 0.25, 1.0],
        ),
      ),
      child: SafeArea(
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 120),
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppTheme.gold.withValues(alpha: 0.18),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: AppTheme.gold.withValues(alpha: 0.4),
                    ),
                  ),
                  child: const Icon(
                    Icons.auto_awesome_rounded,
                    color: AppTheme.goldSoft,
                    size: 26,
                  ),
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Noor AI DJ',
                        style: TextStyle(
                          color: AppTheme.textPrimary,
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Text(
                        'Describe your heart\'s mood or pick a spiritual focus',
                        style: TextStyle(
                          color: AppTheme.textSecondary,
                          fontSize: 12.5,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            // Natural language prompt bar
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: AppTheme.surfaceElevated,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppTheme.divider),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _promptController,
                      textInputAction: TextInputAction.send,
                      onSubmitted: (val) {
                        if (val.trim().isNotEmpty) {
                          _runRecommendation(val);
                        }
                      },
                      decoration: const InputDecoration(
                        hintText:
                            'e.g. "Yasser Al-Dosari for sleep" or "I feel anxious"...',
                        border: InputBorder.none,
                        contentPadding: EdgeInsets.symmetric(horizontal: 12),
                      ),
                    ),
                  ),
                  FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: AppTheme.emerald,
                      foregroundColor: Colors.black,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    onPressed: () {
                      final text = _promptController.text.trim();
                      if (text.isNotEmpty) {
                        _runRecommendation(text);
                        FocusScope.of(context).unfocus();
                      }
                    },
                    child: const Text(
                      'Generate',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            // Quick mood chips
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final mood in NoorAiService.quickMoodChips)
                  ActionChip(
                    backgroundColor: result?.moodLabel == mood ||
                            result?.query == mood
                        ? AppTheme.emerald.withValues(alpha: 0.22)
                        : AppTheme.surfaceElevated,
                    side: BorderSide(
                      color: result?.query == mood
                          ? AppTheme.emerald
                          : AppTheme.divider,
                    ),
                    label: Text(
                      mood,
                      style: const TextStyle(
                        color: AppTheme.textPrimary,
                        fontSize: 12.5,
                      ),
                    ),
                    onPressed: () {
                      _promptController.text = mood;
                      _runRecommendation(mood);
                    },
                  ),
              ],
            ),
            if (result != null) ...[
              const SizedBox(height: 20),
              // Spiritual insight + generated playlist card
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(20),
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      result.playlist.accentColor.withValues(alpha: 0.45),
                      AppTheme.surface,
                    ],
                  ),
                  border: Border.all(
                    color: result.playlist.accentColor.withValues(alpha: 0.45),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 9,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.4),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            result.playlist.badge,
                            style: const TextStyle(
                              color: AppTheme.goldSoft,
                              fontSize: 10.5,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.8,
                            ),
                          ),
                        ),
                        const Spacer(),
                        Text(
                          '${result.playlist.tracks.length} tracks',
                          style: const TextStyle(
                            color: AppTheme.textSecondary,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text(
                      result.headline,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      result.spiritualNote,
                      style: const TextStyle(
                        color: AppTheme.textPrimary,
                        fontSize: 13.5,
                        height: 1.45,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: FilledButton.icon(
                            style: FilledButton.styleFrom(
                              backgroundColor: AppTheme.emerald,
                              foregroundColor: Colors.black,
                              padding: const EdgeInsets.symmetric(vertical: 13),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(26),
                              ),
                            ),
                            onPressed: () => player.playPlaylist(result.playlist),
                            icon: const Icon(Icons.play_arrow_rounded),
                            label: const Text(
                              'Play AI Mix',
                              style: TextStyle(fontWeight: FontWeight.w700),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        OutlinedButton(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppTheme.textPrimary,
                            side: const BorderSide(color: AppTheme.divider),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 13,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(26),
                            ),
                          ),
                          onPressed: () {
                            Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) => PlaylistDetailScreen(
                                  playlist: result.playlist,
                                ),
                              ),
                            );
                          },
                          child: const Text('Open View'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              // Follow-up refinements
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    const Padding(
                      padding: EdgeInsets.only(right: 8),
                      child: Text(
                        'Refine:',
                        style: TextStyle(
                          color: AppTheme.textSecondary,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    for (final chip in result.followUpChips)
                      Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ActionChip(
                          backgroundColor: AppTheme.surfaceElevated,
                          label: Text(
                            chip,
                            style: const TextStyle(
                              color: AppTheme.goldSoft,
                              fontSize: 12,
                            ),
                          ),
                          onPressed: () {
                            _promptController.text = chip;
                            _runRecommendation(chip);
                          },
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              Text(
                'Curated Tracks',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 8),
              for (int i = 0; i < result.playlist.tracks.length; i++)
                TrackTile(
                  track: result.playlist.tracks[i],
                  indexNumber: i + 1,
                  onTap: () => player.playTrack(
                    result.playlist.tracks[i],
                    contextQueue: result.playlist.tracks,
                  ),
                ),
            ],
          ],
        ),
      ),
    );
  }
}
