import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:video_player/video_player.dart';

import '../../res/app_colors.dart';
import '../../utils/app_size.dart';
import '../../utils/snackbar.dart';
import '../../viewmodel/player_viewmodel.dart';
import '../../widgets/app_button.dart';
import '../../widgets/app_text.dart';

class PlayerView extends StatefulWidget {
  const PlayerView({
    super.key,
    required this.courseId,
    required this.lessonId,
    required this.lessonTitle,
    required this.courseTitle,
    this.type = 'video',
    this.content = '',
    this.mediaId,
  });

  final String courseId;
  final String lessonId;
  final String lessonTitle;
  final String courseTitle;
  final String type;
  final String content;
  final String? mediaId;

  @override
  State<PlayerView> createState() => _PlayerViewState();
}

class _PlayerViewState extends State<PlayerView> {
  PlayerViewModel? _playerVm;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _playerVm?.initLesson(
        courseId: widget.courseId,
        lessonId: widget.lessonId,
        lessonTitle: widget.lessonTitle,
        courseTitle: widget.courseTitle,
        content: widget.content,
        mediaId: widget.mediaId,
      );
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _playerVm = context.read<PlayerViewModel>();
  }

  @override
  void deactivate() {
    final vm = _playerVm;
    if (vm != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        vm.saveCurrentPosition(silent: true);
      });
    }
    super.deactivate();
  }

  String _fmt(Duration d) {
    final m = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final s = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<PlayerViewModel>();
    final ctrl = vm.controller;

    return Scaffold(
      appBar: AppBar(
        title: AppText(
          widget.lessonTitle,
          size: AppSizes.sectionTitle,
          weight: FontWeight.w600,
          maxLines: 1,
        ),
      ),
      body: SafeArea(
        child: ListView(
          padding: AppSizes.pagePadding,
          children: [
            AspectRatio(
              aspectRatio: 16 / 9,
              child: Container(
                decoration: BoxDecoration(
                  color: Colors.black,
                  borderRadius: BorderRadius.circular(AppSizes.cardRadius),
                ),
                clipBehavior: Clip.antiAlias,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    if (ctrl != null && ctrl.value.isInitialized)
                      VideoPlayer(ctrl),
                    if (vm.buffering)
                      const CircularProgressIndicator(color: Colors.white),
                    if (vm.errorMessage != null)
                      Padding(
                        padding: const EdgeInsets.all(AppSizes.cardPadding),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.wifi_off_rounded,
                              color: Colors.white,
                              size: 36,
                            ),
                            const SizedBox(height: AppSizes.smallGap),
                            AppText(
                              vm.errorMessage!,
                              color: Colors.white,
                              align: TextAlign.center,
                            ),
                            const SizedBox(height: AppSizes.itemGap),
                            ElevatedButton(
                              onPressed: () async {
                                final messenger = ScaffoldMessenger.of(context);
                                final err = await vm.retry();
                                if (!mounted || err == null) return;
                                messenger.showSnackBar(
                                  SnackBar(content: Text(err)),
                                );
                              },
                              child: const AppText('Retry'),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: AppSizes.itemGap),
            if (ctrl != null && ctrl.value.isInitialized) ...[
              VideoProgressIndicator(
                ctrl,
                allowScrubbing: true,
                colors: const VideoProgressColors(
                  playedColor: AppColors.primary,
                  bufferedColor: Colors.black26,
                  backgroundColor: Colors.black12,
                ),
              ),
              const SizedBox(height: AppSizes.smallGap),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  AppText(
                    '${_fmt(ctrl.value.position)} / ${_fmt(ctrl.value.duration)}',
                    size: AppSizes.small,
                    color: AppColors.textSecondary,
                  ),
                  IconButton(
                    onPressed: vm.togglePlayPause,
                    icon: Icon(
                      ctrl.value.isPlaying
                          ? Icons.pause_circle_filled_rounded
                          : Icons.play_circle_filled_rounded,
                      size: 36,
                      color: AppColors.primary,
                    ),
                  ),
                ],
              ),
            ],
            const SizedBox(height: AppSizes.itemGap),
            AppText(
              widget.lessonTitle,
              size: AppSizes.sectionTitle,
              weight: FontWeight.w600,
            ),
            const SizedBox(height: AppSizes.smallGap),
            AppText(
              widget.courseTitle,
              size: AppSizes.label,
              color: AppColors.textSecondary,
            ),
            const SizedBox(height: AppSizes.sectionGap),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: vm.savingProgress
                        ? null
                        : () async {
                      await vm.saveCurrentPosition();
                      if (!context.mounted) return;
                      SnackBarMessage.showSnackBar(
                        context,
                        'Position saved',
                        type: SnackBarType.success,
                      );
                    },
                    child: const AppText('Save position'),
                  ),
                ),
                const SizedBox(width: AppSizes.itemGap),
                Expanded(
                  child: AppButton(
                    text: vm.completed ? 'Completed' : 'Mark complete',
                    isLoading: vm.savingProgress,
                    onPressed: () async {
                      final err = await vm.markComplete();
                      if (!context.mounted) return;
                      SnackBarMessage.showSnackBar(
                        context,
                        err ?? 'Marked as complete',
                        type: err == null
                            ? SnackBarType.success
                            : SnackBarType.error,
                      );
                    },
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}