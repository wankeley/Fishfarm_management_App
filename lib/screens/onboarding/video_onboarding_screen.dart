import 'package:flutter/material.dart';
import 'package:youtube_player_flutter/youtube_player_flutter.dart';
import 'package:provider/provider.dart';
import '../../models/onboarding_tutorial_model.dart';
import '../../providers/auth_provider.dart';
import '../dashboard_screen.dart';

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
        autoPlay: true,
        mute: false,
        disableDragSeek: false,
        loop: false,
        isLive: false,
        forceHD: false,
        enableCaption: true,
      ),
    );

    _controller!.addListener(() {
      if (mounted) {
        // Detect player errors (e.g., embedding disabled, video unavailable)
        if (_controller!.value.hasError) {
          setState(() {
            _hasVideoError = true;
            _isPlaying = false;
          });
        } else {
          setState(() {
            _isPlaying = _controller!.value.isPlaying;
          });
        }
      }
    });
    _isMuted = false;
    _isPlaying = true;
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
    if (_controller != null) {
      if (_isMuted) {
        _controller!.unMute();
        setState(() => _isMuted = false);
      } else {
        _controller!.mute();
        setState(() => _isMuted = true);
      }
    }
  }

  void _togglePlayPause() {
    if (_controller != null) {
      if (_controller!.value.isPlaying) {
        _controller!.pause();
      } else {
        _controller!.play();
      }
    }
  }

  void _replayVideo() {
    if (_controller != null) {
      _controller!.seekTo(Duration.zero);
      _controller!.play();
    }
  }

  Future<void> _completeOnboarding() async {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    await authProvider.completeSetup();
    // AuthCheckWrapper in main.dart will automatically rebuild and route to the correct dashboard
  }

  /// Builds a fallback widget when the video can't be played
  Widget _buildVideoErrorFallback(OnboardingTutorial tutorial) {
    return Container(
      width: double.infinity,
      height: (MediaQuery.of(context).size.width - 32) * 9 / 16,
      decoration: BoxDecoration(
        color: Colors.black,
        borderRadius: BorderRadius.circular(16),
        image: DecorationImage(
          image: NetworkImage(
            YoutubePlayer.getThumbnail(videoId: tutorial.youtubeVideoId),
          ),
          fit: BoxFit.cover,
          colorFilter: ColorFilter.mode(
            Colors.black.withValues(alpha: 0.5),
            BlendMode.darken,
          ),
        ),
      ),
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.videocam_off_rounded,
              color: Colors.white70,
              size: 48,
            ),
            const SizedBox(height: 12),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 24),
              child: Text(
                'Video unavailable for in-app playback.\nYou can still read the guide below.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.white70,
                  fontSize: 13,
                  height: 1.4,
                ),
              ),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: () {
                // Retry loading the video
                setState(() {
                  _initController(tutorial.youtubeVideoId);
                });
              },
              icon: const Icon(Icons.refresh_rounded, color: Colors.white, size: 18),
              label: const Text(
                'Retry',
                style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
              ),
              style: OutlinedButton.styleFrom(
                side: const BorderSide(color: Colors.white54),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: Text(
          'Farmer Onboarding (${_currentPage + 1}/${_tutorials.length})',
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: Colors.black87),
        ),
        actions: [
          TextButton(
            onPressed: _completeOnboarding,
            child: const Text(
              'Skip',
              style: TextStyle(color: Colors.blue, fontWeight: FontWeight.bold, fontSize: 15),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            // Page View Carousel
            Expanded(
              child: PageView.builder(
                controller: _pageController,
                onPageChanged: _onPageChanged,
                itemCount: _tutorials.length,
                itemBuilder: (context, index) {
                  final tutorial = _tutorials[index];

                  return SingleChildScrollView(
                    padding: const EdgeInsets.symmetric(horizontal: 16.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Category Badge
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                          decoration: BoxDecoration(
                            color: Colors.blue.shade100,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            tutorial.category.toUpperCase(),
                            style: TextStyle(
                              color: Colors.blue.shade900,
                              fontWeight: FontWeight.bold,
                              fontSize: 11,
                              letterSpacing: 1.1,
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          tutorial.title,
                          style: theme.textTheme.headlineSmall?.copyWith(
                            fontWeight: FontWeight.bold,
                            color: Colors.blue.shade900,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          tutorial.subtitle,
                          style: TextStyle(fontSize: 14, color: Colors.grey.shade700),
                        ),
                        const SizedBox(height: 16),

                        // Video Player Card Container (with error fallback)
                        ClipRRect(
                          borderRadius: BorderRadius.circular(16),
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
                                        progressIndicatorColor: Colors.blue,
                                        progressColors: const ProgressBarColors(
                                          playedColor: Colors.blue,
                                          handleColor: Colors.blueAccent,
                                        ),
                                      )
                                    else
                                      Image.network(
                                        YoutubePlayer.getThumbnail(videoId: tutorial.youtubeVideoId),
                                        fit: BoxFit.cover,
                                        width: double.infinity,
                                        // Set height to maintain a 16:9 aspect ratio
                                        height: (MediaQuery.of(context).size.width - 32) * 9 / 16,
                                      ),

                                    // Top Controls Overlay (Mute / Replay)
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
                                              _isMuted ? Icons.volume_off : Icons.volume_up,
                                              color: Colors.white,
                                            ),
                                            onPressed: _toggleMute,
                                            tooltip: _isMuted ? 'Unmute' : 'Mute',
                                          ),
                                          const SizedBox(width: 8),
                                          IconButton(
                                            style: IconButton.styleFrom(
                                              backgroundColor: Colors.black54,
                                            ),
                                            icon: const Icon(
                                              Icons.replay,
                                              color: Colors.white,
                                            ),
                                            onPressed: _replayVideo,
                                            tooltip: 'Replay Video',
                                          ),
                                        ],
                                      ),
                                    ),

                                    // Play/Pause overlay button when paused
                                    if (!_isPlaying && _currentPage == index)
                                      GestureDetector(
                                        onTap: _togglePlayPause,
                                        child: Container(
                                          padding: const EdgeInsets.all(16),
                                          decoration: const BoxDecoration(
                                            color: Colors.black45,
                                            shape: BoxShape.circle,
                                          ),
                                          child: const Icon(
                                            Icons.play_arrow,
                                            size: 48,
                                            color: Colors.white,
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                        ),

                        const SizedBox(height: 20),

                        // Description
                        Text(
                          tutorial.description,
                          style: const TextStyle(fontSize: 14, height: 1.4, color: Colors.black87),
                        ),

                        const SizedBox(height: 16),

                        // Key Takeaways Box
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: Colors.blue.shade100),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withAlpha(10),
                                blurRadius: 8,
                                offset: const Offset(0, 2),
                              ),
                            ],
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Icon(Icons.lightbulb, color: Colors.amber.shade700, size: 20),
                                  const SizedBox(width: 8),
                                  const Text(
                                    'Key Practical Takeaways',
                                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                                  ),
                                ],
                              ),
                              const Divider(height: 16),
                              ...tutorial.keyTakeaways.map(
                                (item) => Padding(
                                  padding: const EdgeInsets.only(bottom: 6.0),
                                  child: Row(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      const Icon(Icons.check_circle_outline, size: 16, color: Colors.green),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: Text(
                                          item,
                                          style: const TextStyle(fontSize: 13, color: Colors.black87),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 20),
                      ],
                    ),
                  );
                },
              ),
            ),

            // Bottom Navigation Control Bar
            Container(
              padding: const EdgeInsets.all(16.0),
              decoration: BoxDecoration(
                color: Colors.white,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withAlpha(15),
                    blurRadius: 10,
                    offset: const Offset(0, -2),
                  ),
                ],
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  // Indicators
                  Row(
                    children: List.generate(
                      _tutorials.length,
                      (index) => AnimatedContainer(
                        duration: const Duration(milliseconds: 300),
                        margin: const EdgeInsets.only(right: 6),
                        height: 8,
                        width: _currentPage == index ? 24 : 8,
                        decoration: BoxDecoration(
                          color: _currentPage == index ? Colors.blue.shade600 : Colors.grey.shade300,
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                    ),
                  ),

                  // Next / Get Started Button
                  ElevatedButton(
                    onPressed: () {
                      if (_currentPage < _tutorials.length - 1) {
                        _pageController.nextPage(
                          duration: const Duration(milliseconds: 350),
                          curve: Curves.easeInOut,
                        );
                      } else {
                        _completeOnboarding();
                      }
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.blue.shade600,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          _currentPage == _tutorials.length - 1 ? 'Get Started' : 'Next Step',
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                        ),
                        const SizedBox(width: 6),
                        Icon(
                          _currentPage == _tutorials.length - 1 ? Icons.check : Icons.arrow_forward,
                          size: 18,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

