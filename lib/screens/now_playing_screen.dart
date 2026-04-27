import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/music_provider.dart';

class NowPlayingScreen extends StatelessWidget {
  const NowPlayingScreen({super.key});

  String _formatDuration(Duration d) {
    String minutes = (d.inMinutes % 60).toString().padLeft(2, '0');
    String seconds = (d.inSeconds % 60).toString().padLeft(2, '0');
    return "$minutes:$seconds";
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Consumer<MusicProvider>(
        builder: (context, provider, child) {
          final imageUrl = provider.currentSongImage.isNotEmpty 
             ? provider.currentSongImage 
             : 'https://images.unsplash.com/photo-1614613535308-eb5fbd3d2c17?fit=crop&w=800';
             
          dynamic currentSongData;
          if (provider.currentIndex >= 0 && provider.currentIndex < provider.currentPlaylist.length) {
            currentSongData = provider.currentPlaylist[provider.currentIndex];
          }

          return Stack(
            children: [
              // 1. Background Image Full Screen
              Positioned.fill(
                child: Image.network(
                  imageUrl,
                  fit: BoxFit.cover,
                  errorBuilder: (c,e,s) => Container(color: Colors.grey.shade900),
                ),
              ),
              
              // 2. Dark Gradient Overlay to make text readable (Heavy at bottom, light at top)
              Positioned.fill(
                child: Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.black.withOpacity(0.4), // Top
                        Colors.black.withOpacity(0.2), // Middle
                        Colors.black.withOpacity(0.8), // Lower Middle
                        Colors.black.withOpacity(1.0), // Bottom
                      ],
                      stops: const [0.0, 0.4, 0.7, 1.0],
                    ),
                  ),
                ),
              ),

              // 3. Main Content Layer
              SafeArea(
                child: Column(
                  children: [
                    // Top Bar
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 16.0),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          IconButton(
                            icon: const Icon(Icons.keyboard_arrow_down, color: Colors.white, size: 36),
                            onPressed: () => Navigator.pop(context),
                          ),
                          Column(
                            children: [
                              const Text(
                                "PLAYING FROM PLAYLIST",
                                style: TextStyle(color: Colors.white70, fontSize: 10, letterSpacing: 1.5, fontWeight: FontWeight.bold),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                provider.currentSongTitle,
                                maxLines: 1, overflow: TextOverflow.ellipsis,
                                style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold),
                              ),
                            ],
                          ),
                          IconButton(
                            icon: const Icon(Icons.more_vert, color: Colors.white),
                            onPressed: () {},
                          ),
                        ],
                      ),
                    ),

                    const Spacer(),

                    // Bottom Content (Title, Controls, etc.)
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 24.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Title and Favorite button
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      provider.currentSongTitle,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 26,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      provider.currentSongArtist,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        color: Colors.white.withOpacity(0.7),
                                        fontSize: 16,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 16),
                              IconButton(
                                icon: Icon(
                                  (currentSongData != null && provider.isFavorite(currentSongData))
                                    ? Icons.favorite 
                                    : Icons.add_circle_outline,
                                  color: (currentSongData != null && provider.isFavorite(currentSongData))
                                    ? Theme.of(context).primaryColor
                                    : Colors.white,
                                  size: 32,
                                ),
                                onPressed: () {
                                  if (currentSongData != null) {
                                    provider.toggleFavorite(currentSongData);
                                  }
                                },
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),

                          // Seek Bar
                          SliderTheme(
                            data: SliderThemeData(
                              trackHeight: 4,
                              thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 6),
                              overlayShape: const RoundSliderOverlayShape(overlayRadius: 14),
                              activeTrackColor: Colors.white,
                              inactiveTrackColor: Colors.white.withOpacity(0.3),
                              thumbColor: Colors.white,
                            ),
                            child: Slider(
                              min: 0.0,
                              max: provider.duration.inMilliseconds.toDouble() > 0 ? provider.duration.inMilliseconds.toDouble() : 1.0,
                              value: (provider.position.inMilliseconds.toDouble()).clamp(0.0, provider.duration.inMilliseconds.toDouble() > 0 ? provider.duration.inMilliseconds.toDouble() : 1.0),
                              onChanged: (value) => provider.seek(Duration(milliseconds: value.toInt())),
                            ),
                          ),

                          // Timestamps
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                _formatDuration(provider.position),
                                style: TextStyle(color: Colors.white.withOpacity(0.7), fontSize: 12),
                              ),
                              Text(
                                _formatDuration(provider.duration),
                                style: TextStyle(color: Colors.white.withOpacity(0.7), fontSize: 12),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),

                          // Playback Controls
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              IconButton(
                                icon: Icon(
                                  Icons.shuffle,
                                  color: provider.isShuffling ? Theme.of(context).primaryColor : Colors.white.withOpacity(0.7),
                                  size: 28,
                                ),
                                onPressed: () => provider.toggleShuffle(),
                              ),
                              IconButton(
                                icon: const Icon(
                                  Icons.skip_previous,
                                  color: Colors.white,
                                  size: 45,
                                ),
                                onPressed: () => provider.playPrevious(),
                              ),
                              GestureDetector(
                                onTap: () => provider.togglePlayPause(),
                                child: Container(
                                  width: 75,
                                  height: 75,
                                  decoration: const BoxDecoration(
                                    color: Colors.white,
                                    shape: BoxShape.circle,
                                  ),
                                  child: Icon(
                                    provider.isPlaying ? Icons.pause : Icons.play_arrow,
                                    color: Colors.black,
                                    size: 40,
                                  ),
                                ),
                              ),
                              IconButton(
                                icon: const Icon(
                                  Icons.skip_next,
                                  color: Colors.white,
                                  size: 45,
                                ),
                                onPressed: () => provider.playNext(),
                              ),
                              IconButton(
                                icon: Icon(
                                  provider.isRepeating ? Icons.repeat_one : Icons.repeat,
                                  color: provider.isRepeating ? Theme.of(context).primaryColor : Colors.white.withOpacity(0.7),
                                  size: 28,
                                ),
                                onPressed: () => provider.toggleRepeat(),
                              ),
                            ],
                          ),
                          const SizedBox(height: 24),

                          // Bottom Action Icons
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              IconButton(
                                icon: Icon(Icons.devices, color: Colors.white.withOpacity(0.7), size: 24),
                                onPressed: () {},
                              ),
                              Row(
                                children: [
                                  IconButton(
                                    icon: Icon(Icons.share_outlined, color: Colors.white.withOpacity(0.7), size: 24),
                                    onPressed: () {},
                                  ),
                                  IconButton(
                                    icon: Icon(Icons.queue_music, color: Colors.white.withOpacity(0.7), size: 24),
                                    onPressed: () {},
                                  ),
                                ],
                              )
                            ],
                          ),
                          const SizedBox(height: 20),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
