import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:youtube_player_flutter/youtube_player_flutter.dart';
import '../../models/onboarding_tutorial_model.dart';
import '../../providers/auth_provider.dart';
import '../../theme/app_theme.dart';
import '../../widgets/app_widgets.dart';

class VideoOnboardingScreen extends StatefulWidget {
  const VideoOnboardingScreen({super.key});

  @override
  State<VideoOnboardingScreen> createState() => _VideoOnboardingScreenState();
}

class _VideoOnboardingScreenState extends State<VideoOnboardingScreen> {
  final PageController _pageController = PageController();
  final List<OnboardingTutorial> _tutorials = OnboardingTutorial.defaultTutorials;

  int _currentPage = 0;
  YoutubePlayerController? _controller;
  bool _isMuted = false;
  bool _isPlaying = false;
  bool _hasVideoError = false;

  @override
  void initState() {
    super.initState();
    _initController(_tutorials[0].youtubeVideoId);
  }

  void _initController(String videoId) {
    _controller?.dispose();
    _hasVideoError = false;

    _controller = YoutubePlayerController(
      initialVideoId: videoId,
      flags: const YoutubePlayerFlags(
        autoPlay: false,
        mute: false,
        disableDragSeek: false,
        loop: false,
        isLive: false,
        forceHD: false,
        enableCaption: true,
      ),
    );

    _controller!.addListener(() {
      if (!mounted) return;
      if (_controller!.value.hasError) {
        setState(() {
          _hasVideoError = true;
          _isPlaying = false;
        });
      } else {
        setState(() => _isPlaying = _controller!.value.isPlaying);
      }
    });
    _isMuted = false;
    _isPlaying = false;
  }

  @override
  void dispose() {
    _controller?.dispose();
    _pageController.dispose();
    super.dispose();
  }

  void _onPageChanged(int page) {
    setState(() {
      _currentPage = page;
      _initController(_tutorials[page].youtubeVideoId);
    });
  }

  void _toggleMute() {
    if (_controller == null) return;
    if (_isMuted) {
      _controller!.unMute();
    } else {
      _controller!.mute();
    }
    setState(() => _isMuted = !_isMuted);
  }

  void _togglePlayPause() {
    if (_controller == null) return;
    if (_controller!.value.isPlaying) {
      _controller!.pause();
    } else {
      _controller!.play();
    }
  }

  void _replayVideo() {
    if (_controller == null) return;
    _controller!.seekTo(Duration.zero);
    _controller!.play();
  }

  Future<void> _completeOnboarding() async {
    if (Navigator.canPop(context)) {
      Navigator.pop(context);
      return;
    }
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    await authProvider.completeSetup();
  }

  Widget _buildVideoErrorFallback(OnboardingTutorial tutorial) {
    final height = (MediaQuery.of(context).size.width - 36) * 9 / 16;
    return Container(
      width: double.infinity,
      height: height,
      decoration: BoxDecoration(
        color: AppColors.surfaceElevated,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
      ),
      child: Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.videocam_off_rounded, color: AppColors.textSecondary, size: 42),
              const SizedBox(height: 10),
              Text(
                'Video unavailable offline.\nAll key takeaways are available below.',
                textAlign: TextAlign.center,
                style: GoogleFonts.poppins(
                  color: AppColors.textSecondary,
                  fontSize: 12.5,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: () => setState(() => _initController(tutorial.youtubeVideoId)),
                icon: const Icon(Icons.refresh_rounded, size: 17),
                label: const Text('Retry'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        leading: Navigator.canPop(context)
            ? IconButton(
                icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
                onPressed: () => Navigator.pop(context),
              )
            : null,
        title: Text('Onboarding (${_currentPage + 1}/${_tutorials.length})'),
        actions: [
          TextButton(
            onPressed: _completeOnboarding,
            child: Text(
              Navigator.canPop(context) ? 'Close' : 'Skip',
              style: GoogleFonts.poppins(
                color: AppColors.accentCyan,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
      body: AppBackground(
        child: SafeArea(
          child: Column(
            children: [
              Expanded(
                child: PageView.builder(
                  controller: _pageController,
                  onPageChanged: _onPageChanged,
                  itemCount: _tutorials.length,
                  itemBuilder: (context, index) {
                    final tutorial = _tutorials[index];
                    final videoHeight = (MediaQuery.of(context).size.width - 36) * 9 / 16;

                    return SingleChildScrollView(
                      physics: const BouncingScrollPhysics(),
                      padding: const EdgeInsets.fromLTRB(18, 10, 18, 20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          StatusPill(
                            label: tutorial.category.toUpperCase(),
                            color: AppColors.accentCyan,
                          ),
                          const SizedBox(height: 10),
                          Text(
                            tutorial.title,
                            style: GoogleFonts.poppins(
                              fontSize: 22,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            tutorial.subtitle,
                            style: GoogleFonts.poppins(
                              fontSize: 13,
                              color: AppColors.textSecondary,
                            ),
                          ),
                          const SizedBox(height: 16),

                          ClipRRect(
                            borderRadius: BorderRadius.circular(18),
                            child: _hasVideoError && _currentPage == index
                                ? _buildVideoErrorFallback(tutorial)
                                : Container(
                                    color: Colors.black,
                                    child: Stack(
                                      alignment: Alignment.center,
                                      children: [
                                        if (_controller != null && _currentPage == index)
                                          YoutubePlayer(
                                            controller: _controller!,
                                            showVideoProgressIndicator: true,
                                            progressIndicatorColor: AppColors.accentCyan,
                                            progressColors: const ProgressBarColors(
                                              playedColor: AppColors.accentCyan,
                                              handleColor: AppColors.accentSky,
                                            ),
                                          )
                                        else
                                          Image.network(
                                            YoutubePlayer.getThumbnail(
                                              videoId: tutorial.youtubeVideoId,
                                            ),
                                            fit: BoxFit.cover,
                                            width: double.infinity,
                                            height: videoHeight,
                                            errorBuilder: (_, __, ___) => SizedBox(
                                              width: double.infinity,
                                              height: videoHeight,
                                              child: const Center(
                                                child: Icon(
                                                  Icons.play_circle_outline_rounded,
                                                  size: 56,
                                                  color: AppColors.textMuted,
                                                ),
                                              ),
                                            ),
                                          ),
                                        Positioned(
                                          top: 10,
                                          right: 10,
                                          child: Row(
                                            children: [
                                              IconButton(
                                                style: IconButton.styleFrom(
                                                  backgroundColor: Colors.black54,
                                                ),
                                                icon: Icon(
                                                  _isMuted
                                                      ? Icons.volume_off_rounded
                                                      : Icons.volume_up_rounded,
                                                  color: Colors.white,
                                                  size: 20,
                                                ),
                                                onPressed: _toggleMute,
                                              ),
                                              const SizedBox(width: 6),
                                              IconButton(
                                                style: IconButton.styleFrom(
                                                  backgroundColor: Colors.black54,
                                                ),
                                                icon: const Icon(
                                                  Icons.replay_rounded,
                                                  color: Colors.white,
                                                  size: 20,
                                                ),
                                                onPressed: _replayVideo,
                                              ),
                                            ],
                                          ),
                                        ),
                                        if (!_isPlaying && _currentPage == index)
                                          GestureDetector(
                                            onTap: _togglePlayPause,
                                            child: Container(
                                              padding: const EdgeInsets.all(14),
                                              decoration: BoxDecoration(
                                                color: Colors.black.withValues(alpha: 0.55),
                                                shape: BoxShape.circle,
                                                border: Border.all(
                                                  color: Colors.white.withValues(alpha: 0.35),
                                                ),
                                              ),
                                              child: const Icon(
                                                Icons.play_arrow_rounded,
                                                size: 42,
                                                color: Colors.white,
                                              ),
                                            ),
                                          ),
                                      ],
                                    ),
                                  ),
                          ),
                          const SizedBox(height: 18),

                          Text(
                            tutorial.description,
                            style: GoogleFonts.poppins(
                              fontSize: 13.5,
                              height: 1.45,
                              color: AppColors.textSecondary,
                            ),
                          ),
                          const SizedBox(height: 16),

                          GlassCard(
                            padding: const EdgeInsets.all(18),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    const Icon(
                                      Icons.lightbulb_rounded,
                                      color: AppColors.accentAmber,
                                      size: 20,
                                    ),
                                    const SizedBox(width: 8),
                                    Text(
                                      'Key Practical Takeaways',
                                      style: GoogleFonts.poppins(
                                        fontWeight: FontWeight.w700,
                                        fontSize: 14,
                                      ),
                                    ),
                                  ],
                                ),
                                const Divider(height: 18),
                                ...tutorial.keyTakeaways.map(
                                  (item) => Padding(
                                    padding: const EdgeInsets.only(bottom: 8),
                                    child: Row(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        const Icon(
                                          Icons.check_circle_rounded,
                                          size: 17,
                                          color: AppColors.accentEmerald,
                                        ),
                                        const SizedBox(width: 10),
                                        Expanded(
                                          child: Text(
                                            item,
                                            style: GoogleFonts.poppins(
                                              fontSize: 13,
                                              color: AppColors.textPrimary,
                                              height: 1.35,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),

              Container(
                padding: const EdgeInsets.fromLTRB(18, 12, 18, 16),
                decoration: BoxDecoration(
                  color: AppColors.canvas,
                  border: Border(top: BorderSide(color: AppColors.border)),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: List.generate(
                        _tutorials.length,
                        (index) => AnimatedContainer(
                          duration: const Duration(milliseconds: 280),
                          margin: const EdgeInsets.only(right: 6),
                          height: 8,
                          width: _currentPage == index ? 24 : 8,
                          decoration: BoxDecoration(
                            color: _currentPage == index
                                ? AppColors.accentCyan
                                : AppColors.textMuted.withValues(alpha: 0.4),
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                      ),
                    ),
                    ElevatedButton.icon(
                      onPressed: () {
                        if (_currentPage < _tutorials.length - 1) {
                          _pageController.nextPage(
                            duration: const Duration(milliseconds: 320),
                            curve: Curves.easeInOut,
                          );
                        } else {
                          _completeOnboarding();
                        }
                      },
                      icon: Icon(
                        _currentPage == _tutorials.length - 1
                            ? Icons.check_rounded
                            : Icons.arrow_forward_rounded,
                        size: 18,
                      ),
                      label: Text(
                        _currentPage == _tutorials.length - 1 ? 'Done' : 'Next Step',
                      ),
                      style: ElevatedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
