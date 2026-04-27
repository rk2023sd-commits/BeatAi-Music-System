import 'dart:math';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../ui/glass_morphism.dart';
import '../providers/music_provider.dart';
import '../screens/now_playing_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with SingleTickerProviderStateMixin {
  late AnimationController _spinController;
  int _currentTab = 0; // Start on Home tab
  String? _activeLibraryView; // null means show lists, "Favorites" or "PlaylistName" shows songs

  final TextEditingController _searchController = TextEditingController();

  final List<Map<String, dynamic>> _spotifyCategories = [
    {"title": "Made For You", "color": const Color(0xFF8D67AB), "image": "https://images.unsplash.com/photo-1511671782779-c97d3d27a1d4?w=200&h=200&fit=crop"},
    {"title": "Up-comin...", "color": const Color(0xFF148A08), "image": "https://images.unsplash.com/photo-1514525253161-7a46d19cd819?w=200&h=200&fit=crop"},
    {"title": "New Relea...", "color": const Color(0xFFA5673F), "image": "https://images.unsplash.com/photo-1493225457124-a1a2a5f5f403?w=200&h=200&fit=crop"},
    {"title": "Cricket Fever", "color": const Color(0xFF148A08), "image": "https://images.unsplash.com/photo-1507838153414-b4b713384a76?w=200&h=200&fit=crop"},
    {"title": "Summer", "color": const Color(0xFF1E3264), "image": "https://images.unsplash.com/photo-1459749411175-04bf5292ceea?w=200&h=200&fit=crop"},
    {"title": "Hindi", "color": const Color(0xFFE8115B), "image": "https://images.unsplash.com/photo-1511379938547-c1f69419868d?w=200&h=200&fit=crop"},
    {"title": "Tamil", "color": const Color(0xFFE13300), "image": "https://images.unsplash.com/photo-1522869635100-9f4c5e86af0c?w=200&h=200&fit=crop"},
    {"title": "Charts", "color": const Color(0xFF8D67AB), "image": "https://images.unsplash.com/photo-1505740420928-5e560c06d30e?w=200&h=200&fit=crop"},
    {"title": "Podcast C...", "color": const Color(0xFF1E3264), "image": "https://images.unsplash.com/photo-1483032469466-b937c425697b?w=200&h=200&fit=crop"},
    {"title": "Pop", "color": const Color(0xFF1E3264), "image": "https://images.unsplash.com/photo-1524678606370-a47ad25cb82a?w=200&h=200&fit=crop"},
    {"title": "Punjabi", "color": const Color(0xFFB02897), "image": "https://images.unsplash.com/photo-1506157786151-b8491531f063?w=200&h=200&fit=crop"},
    {"title": "Telugu", "color": const Color(0xFFE13300), "image": "https://images.unsplash.com/photo-1478147427282-58a87a120781?w=200&h=200&fit=crop"},
    {"title": "Malayalam", "color": const Color(0xFF1E3264), "image": "https://images.unsplash.com/photo-1470225620780-dba8ba36b745?w=200&h=200&fit=crop"},
    {"title": "Discover", "color": const Color(0xFF8D67AB), "image": "https://images.unsplash.com/photo-1511671782779-c97d3d27a1d4?w=200&h=200&fit=crop"},
    {"title": "Radio", "color": const Color(0xFFE8115B), "image": "https://images.unsplash.com/photo-1514525253161-7a46d19cd819?w=200&h=200&fit=crop"},
  ];

  @override
  void initState() {
    super.initState();
    _spinController = AnimationController(vsync: this, duration: const Duration(seconds: 15));
  }

  @override
  void dispose() {
    _spinController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  void _showCreatePlaylistDialog(BuildContext context, MusicProvider provider) {
    String name = "";
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF1E1E1E),
        title: const Text("New Playlist", style: TextStyle(color: Colors.white)),
        content: TextField(
          style: const TextStyle(color: Colors.white),
          decoration: const InputDecoration(hintText: "Enter playlist name", hintStyle: TextStyle(color: Colors.white54)),
          onChanged: (val) => name = val,
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text("Cancel")),
          TextButton(
            onPressed: () { provider.createPlaylist(name); Navigator.pop(context); },
            child: const Text("Create"),
          ),
        ],
      )
    );
  }

  void _showAddToPlaylistMenu(BuildContext context, MusicProvider provider, dynamic song) {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF1E1E1E),
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (context) {
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text("Add to Playlist", style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
              const SizedBox(height: 16),
              if (provider.customPlaylists.isEmpty) const Padding(padding: EdgeInsets.all(16.0), child: Text("No playlists yet.", style: TextStyle(color: Colors.white54))),
              ...provider.customPlaylists.keys.map((playlistName) => ListTile(
                leading: const Icon(Icons.queue_music, color: Colors.white54),
                title: Text(playlistName, style: const TextStyle(color: Colors.white)),
                onTap: () {
                  provider.addToPlaylist(playlistName, song);
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Added to $playlistName", style: const TextStyle(color: Colors.white)), backgroundColor: Theme.of(context).primaryColor));
                },
              )),
              const Divider(color: Colors.white24),
              ListTile(
                leading: const Icon(Icons.add_circle_outline, color: Colors.white),
                title: const Text("Create New Playlist", style: TextStyle(color: Colors.white)),
                onTap: () { Navigator.pop(context); _showCreatePlaylistDialog(context, provider); },
              )
            ],
          ),
        );
      }
    );
  }

  Widget _buildSongTile(MusicProvider musicProvider, dynamic songData, List<dynamic> contextPlaylist) {
    final String title = songData['name'] ?? 'Unknown';
    final String artist = songData['primaryArtists'] ?? 'Unknown';
    String image = '';
    var images = songData['image'] as List?;
    if (images != null && images.isNotEmpty) image = images.last['link'] ?? '';
    
    final isCurrent = musicProvider.currentSongTitle == title;
    
    return Container(
      margin: const EdgeInsets.only(bottom: 8.0),
      decoration: BoxDecoration(
        color: isCurrent ? Theme.of(context).primaryColor.withOpacity(0.1) : Colors.transparent,
        borderRadius: BorderRadius.circular(12),
      ),
      child: ListTile(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        contentPadding: const EdgeInsets.symmetric(vertical: 4.0, horizontal: 8.0),
        leading: ClipRRect(
          borderRadius: BorderRadius.circular(8.0),
          child: image.isNotEmpty ? Image.network(
             image, width: 60, height: 60, fit: BoxFit.cover,
             errorBuilder: (c, e, s) => const Icon(Icons.music_note, color: Colors.white54, size: 40),
          ) : const SizedBox(width: 60, height: 60, child: Icon(Icons.music_note, color: Colors.white54, size: 40)),
        ),
        title: Text(
          title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            color: isCurrent ? Theme.of(context).primaryColor : Colors.white,
            fontWeight: isCurrent ? FontWeight.bold : FontWeight.normal,
          ),
        ),
        subtitle: Text(artist, maxLines: 1, style: const TextStyle(color: Colors.white54)),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              icon: Icon(
                musicProvider.isFavorite(songData) ? Icons.favorite : Icons.favorite_border,
                color: musicProvider.isFavorite(songData) ? Theme.of(context).primaryColor : Colors.white54,
              ),
              onPressed: () => musicProvider.toggleFavorite(songData),
            ),
            IconButton(
              icon: const Icon(Icons.more_vert, color: Colors.white54),
              onPressed: () => _showAddToPlaylistMenu(context, musicProvider, songData),
            ),
          ],
        ),
        onTap: () => musicProvider.playSong(songData, contextPlaylist),
      ),
    );
  }

  // --- HOME TAB --
  Widget _buildHomeTab(MusicProvider provider) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        GestureDetector(
          onTap: () => Navigator.pushNamed(context, '/ai_assistant'),
          child: GlassMorphicContainer(
            blur: 20, borderRadius: 20, baseColor: Theme.of(context).primaryColor.withOpacity(0.8),
            child: Padding(
              padding: const EdgeInsets.all(20.0),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('AI Music Assistant', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w900, color: Colors.white)),
                        const SizedBox(height: 6),
                        Text('Describe your mood and get a perfect playlist instantly.', style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: Colors.white.withOpacity(0.8))),
                      ],
                    ),
                  ),
                  const SizedBox(width: 16),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: const BoxDecoration(color: Colors.white24, shape: BoxShape.circle),
                    child: const Icon(Icons.mic, color: Colors.white, size: 30),
                  )
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 32),
        const Text("Trending Hits", style: TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.bold)),
        const SizedBox(height: 16),
        if (provider.isHomeLoading)
          const Center(child: CircularProgressIndicator())
        else if (provider.homeTrendingSongs.isEmpty)
          const Text("Could not load trending songs", style: TextStyle(color: Colors.white54))
        else
          SizedBox(
            height: 200,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              itemCount: provider.homeTrendingSongs.length,
              itemBuilder: (context, index) {
                final songDetail = provider.homeTrendingSongs[index];
                final String title = songDetail['name'] ?? 'Unknown';
                final String artist = songDetail['primaryArtists'] ?? 'Unknown';
                String image = '';
                var images = songDetail['image'] as List?;
                if (images != null && images.isNotEmpty) image = images.last['link'] ?? '';
                
                return GestureDetector(
                  onTap: () => provider.playSong(songDetail, provider.homeTrendingSongs),
                  child: Container(
                    width: 140,
                    margin: const EdgeInsets.only(right: 16.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: image.isNotEmpty ? Image.network(image, width: 140, height: 140, fit: BoxFit.cover) : Container(width: 140, height: 140, color: Colors.grey),
                        ),
                        const SizedBox(height: 8),
                        Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                        Text(artist, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white54, fontSize: 12)),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
          
        const SizedBox(height: 32),
        const Text("Recent Releases", style: TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.bold)),
        const SizedBox(height: 16),
        if (!provider.isHomeLoading && provider.homeRecentSongs.isNotEmpty)
          ListView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: provider.homeRecentSongs.length > 20 ? 20 : provider.homeRecentSongs.length,
            itemBuilder: (context, index) {
              return _buildSongTile(provider, provider.homeRecentSongs[index], provider.homeRecentSongs);
            },
          ),
      ],
    );
  }

  // --- SEARCH TAB ---
  Widget _buildSearchTab(MusicProvider provider) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // The Sticky White Search Bar mimicking Spotify
        Container(
          height: 48,
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(4)),
          padding: const EdgeInsets.symmetric(horizontal: 12.0),
          child: TextField(
            controller: _searchController,
            style: const TextStyle(color: Colors.black, fontWeight: FontWeight.bold, fontSize: 16),
            textInputAction: TextInputAction.search,
            decoration: InputDecoration(
              icon: const Icon(Icons.search, color: Colors.black, size: 28),
              hintText: 'What do you want to listen to?',
              border: InputBorder.none,
              hintStyle: const TextStyle(color: Colors.black54, fontWeight: FontWeight.bold, fontSize: 16),
              suffixIcon: _searchController.text.isNotEmpty ? IconButton(
                icon: const Icon(Icons.clear, color: Colors.black54),
                onPressed: () {
                  _searchController.clear();
                  provider.searchResults.clear();
                  setState(() {});
                },
              ) : null,
            ),
            onChanged: (val) => setState(() {}),
            onSubmitted: (value) {
              if (value.trim().isNotEmpty) {
                provider.searchSongs(value.trim());
              }
            },
          ),
        ),
        const SizedBox(height: 24),
        
        if (provider.isLoading)
          const Padding(padding: EdgeInsets.all(60.0), child: Center(child: CircularProgressIndicator()))
        else if (provider.searchResults.isEmpty)
          ...[
            const Text('Browse all', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 16),
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                maxCrossAxisExtent: 220, // dynamically changes columns based on screen width
                crossAxisSpacing: 16, 
                mainAxisSpacing: 16, 
                childAspectRatio: 1.8, // Slightly wider
              ),
              itemCount: _spotifyCategories.length,
              itemBuilder: (context, index) {
                final cat = _spotifyCategories[index];
                return InkWell(
                  onTap: () {
                    _searchController.text = cat['title'];
                    provider.searchSongs("${cat['title']} songs");
                  },
                  child: Container(
                    decoration: BoxDecoration(color: cat['color'], borderRadius: BorderRadius.circular(8)),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: LayoutBuilder(
                        builder: (context, constraints) {
                          // Make image size scale based on the container size
                          double imgSize = constraints.maxWidth * 0.45;
                          if (imgSize < 60) imgSize = 60;
                          
                          return Stack(
                            children: [
                              Positioned(
                                top: 12, left: 12, right: 12,
                                child: Text(
                                  cat['title'], 
                                  style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16, color: Colors.white, height: 1.2, letterSpacing: -0.3),
                                  maxLines: 2,
                                ),
                              ),
                              Positioned(
                                bottom: -(imgSize * 0.15), 
                                right: -(imgSize * 0.18),
                                child: Transform.rotate(
                                  angle: 0.45, // Sharper tilt
                                  child: Container(
                                    width: imgSize, 
                                    height: imgSize,
                                    decoration: BoxDecoration(
                                      boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.4), blurRadius: 12, spreadRadius: 3)],
                                      image: DecorationImage(image: NetworkImage(cat['image']), fit: BoxFit.cover),
                                    ),
                                  ),
                                ),
                              )
                            ],
                          );
                        }
                      ),
                    ),
                  ),
                );
              },
            )
          ]
        else
          ...[
            const Text('Top Results', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 16),
            ListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: provider.searchResults.length,
              itemBuilder: (context, index) => _buildSongTile(provider, provider.searchResults[index], provider.searchResults),
            )
          ]
      ],
    );
  }

  // --- LIBRARY TAB ---
  Widget _buildLibraryTab(MusicProvider provider) {
    if (_activeLibraryView != null) {
      List<dynamic> activeSongs = _activeLibraryView == "Liked Songs" ? provider.favoriteSongs : (provider.customPlaylists[_activeLibraryView] ?? []);
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              IconButton(icon: const Icon(Icons.arrow_back, color: Colors.white), onPressed: () => setState(() => _activeLibraryView = null)),
              const SizedBox(width: 8),
              Text(_activeLibraryView!, style: const TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.bold)),
            ],
          ),
          const SizedBox(height: 16),
          activeSongs.isEmpty 
              ? const Padding(padding: EdgeInsets.all(40.0), child: Center(child: Text("This list is empty.", style: TextStyle(color: Colors.white54))))
              : ListView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: activeSongs.length,
                  itemBuilder: (context, index) => _buildSongTile(provider, activeSongs[index], activeSongs),
                )
        ],
      );
    }
    
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text("Your Library", style: TextStyle(color: Colors.white, fontSize: 32, fontWeight: FontWeight.bold)),
        const SizedBox(height: 24),
        ListTile(
          leading: Container(width: 65, height: 65, decoration: BoxDecoration(gradient: LinearGradient(colors: [Theme.of(context).primaryColor, Colors.purple]), borderRadius: BorderRadius.circular(4)), child: const Icon(Icons.favorite, color: Colors.white, size: 30)),
          title: const Text("Liked Songs", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 18)),
          subtitle: Text("${provider.favoriteSongs.length} songs", style: const TextStyle(color: Colors.white54)),
          onTap: () => setState(() => _activeLibraryView = "Liked Songs"),
        ),
        const Padding(padding: EdgeInsets.symmetric(vertical: 20.0), child: Divider(color: Colors.white24, height: 1)),
        const Text("Playlists", style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold)),
        const SizedBox(height: 12),
        ...provider.customPlaylists.keys.map((playlistName) => ListTile(
          contentPadding: EdgeInsets.zero,
          leading: Container(width: 65, height: 65, decoration: BoxDecoration(color: Colors.white12, borderRadius: BorderRadius.circular(4)), child: const Icon(Icons.queue_music, color: Colors.white54, size: 30)),
          title: Text(playlistName, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 18)),
          subtitle: Text("${provider.customPlaylists[playlistName]!.length} songs", style: const TextStyle(color: Colors.white54)),
          onTap: () => setState(() => _activeLibraryView = playlistName),
        )),
        const SizedBox(height: 20),
        InkWell(
          onTap: () => _showCreatePlaylistDialog(context, provider),
          child: Row(
            children: [
              Container(width: 65, height: 65, decoration: BoxDecoration(color: Colors.transparent, border: Border.all(color: Colors.white24, width: 2), borderRadius: BorderRadius.circular(4)), child: const Icon(Icons.add, color: Colors.white54, size: 30)),
              const SizedBox(width: 16),
              const Text("Create New Playlist", style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
            ],
          ),
        ),
      ],
    );
  }

  String _formatDuration(Duration d) {
    String minutes = (d.inMinutes % 60).toString().padLeft(2, '0');
    String seconds = (d.inSeconds % 60).toString().padLeft(2, '0');
    return "$minutes:$seconds";
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF121212),
      appBar: AppBar(
        title: _currentTab == 1 ? Row(
          children: [
            const CircleAvatar(radius: 16, backgroundColor: Colors.blue, child: Text("R", style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold))),
            const SizedBox(width: 12),
            const Text("Search", style: TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.bold)),
          ],
        ) : const Text('BeatAI', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 24, letterSpacing: -0.5)),
        backgroundColor: Colors.transparent,
        elevation: 0,
        actions: _currentTab == 1 ? [
          IconButton(icon: const Icon(Icons.camera_alt_outlined, color: Colors.white), onPressed: () {})
        ] : null,
      ),
      body: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.only(left: 16.0, right: 16.0, top: 4.0, bottom: 160.0),
        child: Consumer<MusicProvider>(
          builder: (context, musicProvider, child) {
            if (_currentTab == 0) return _buildHomeTab(musicProvider);
            if (_currentTab == 1) return _buildSearchTab(musicProvider);
            return _buildLibraryTab(musicProvider); // _currentTab == 2
          }
        ),
      ),
      bottomSheet: Consumer<MusicProvider>(
        builder: (context, musicProvider, child) {
          if (musicProvider.currentSongTitle.isEmpty) {
            return Container(
              height: 70, color: Colors.black.withOpacity(0.9),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  IconButton(icon: Column(mainAxisSize: MainAxisSize.min, children: [Icon(Icons.home_filled, color: _currentTab == 0 ? Colors.white : Colors.white54), if(_currentTab == 0) const Text("Home", style: TextStyle(color: Colors.white, fontSize: 10))]), onPressed: () => setState(() { _currentTab = 0; _activeLibraryView = null; })),
                  IconButton(icon: Column(mainAxisSize: MainAxisSize.min, children: [Icon(Icons.search, color: _currentTab == 1 ? Colors.white : Colors.white54), if(_currentTab == 1) const Text("Search", style: TextStyle(color: Colors.white, fontSize: 10))]), onPressed: () => setState(() { _currentTab = 1; _activeLibraryView = null; })),
                  IconButton(icon: Column(mainAxisSize: MainAxisSize.min, children: [Icon(Icons.library_music, color: _currentTab == 2 ? Colors.white : Colors.white54), if(_currentTab == 2) const Text("Library", style: TextStyle(color: Colors.white, fontSize: 10))]), onPressed: () => setState(() => _currentTab = 2)),
                ],
              ),
            );
          }
          
          if (musicProvider.isPlaying && !_spinController.isAnimating) _spinController.repeat();
          else if (!musicProvider.isPlaying && _spinController.isAnimating) _spinController.stop();
          
          return AnimatedContainer(
            duration: const Duration(milliseconds: 300),
            padding: const EdgeInsets.only(left: 8, right: 8, top: 4, bottom: 0),
            decoration: BoxDecoration(color: const Color(0xFF1E1E1E), boxShadow: [BoxShadow(blurRadius: 10, color: Colors.black.withOpacity(0.5))]),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                GestureDetector(
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const NowPlayingScreen(),
                        fullscreenDialog: true, // Slides up from the bottom natively!
                      ),
                    );
                  },
                  child: Container(
                    margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(color: const Color(0xFF561111), borderRadius: BorderRadius.circular(6)), // Dark red matching Spotify screenshot player color
                    padding: const EdgeInsets.all(8),
                    child: Column(
                    children: [
                      Row(
                        children: [
                          RotationTransition(
                            turns: _spinController,
                            child: Container(
                              height: 40, width: 40,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                boxShadow: [BoxShadow(blurRadius: 10, color: Theme.of(context).primaryColor.withOpacity(0.3))],
                                image: musicProvider.currentSongImage.isNotEmpty ? DecorationImage(image: NetworkImage(musicProvider.currentSongImage), fit: BoxFit.cover) : null,
                              ),
                              child: musicProvider.currentSongImage.isEmpty ? const ColoredBox(color: Colors.grey, child: Icon(Icons.music_note, size: 20)) : null,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(musicProvider.currentSongTitle, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Colors.white)),
                                Text(musicProvider.currentSongArtist, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 11, color: Colors.white70))
                              ],
                            ),
                          ),
                          Row(
                            children: [
                              IconButton(icon: const Icon(Icons.speaker_group_outlined, color: Colors.white, size: 24), onPressed: () {}, padding: EdgeInsets.zero, constraints: const BoxConstraints()),
                              const SizedBox(width: 12),
                              IconButton(icon: Icon(musicProvider.isPlaying ? Icons.pause : Icons.play_arrow, size: 30, color: Colors.white), onPressed: () => musicProvider.togglePlayPause(), padding: EdgeInsets.zero, constraints: const BoxConstraints()),
                            ],
                          )
                        ],
                      ),
                      const SizedBox(height: 4),
                      SliderTheme(
                        data: SliderThemeData(trackHeight: 2, thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 0), overlayShape: const RoundSliderOverlayShape(overlayRadius: 0), activeTrackColor: Colors.white, inactiveTrackColor: Colors.white24, thumbColor: Colors.transparent),
                        child: Slider(
                          min: 0.0, max: musicProvider.duration.inMilliseconds.toDouble() > 0 ? musicProvider.duration.inMilliseconds.toDouble() : 1.0,
                          value: (musicProvider.position.inMilliseconds.toDouble()).clamp(0.0, musicProvider.duration.inMilliseconds.toDouble() > 0 ? musicProvider.duration.inMilliseconds.toDouble() : 1.0),
                          onChanged: (value) => musicProvider.seek(Duration(milliseconds: value.toInt())),
                        ),
                      ),
                    ],
                  ),
                ),
                ),
                Container(
                  height: 60,
                  decoration: const BoxDecoration(color: Colors.transparent),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      InkWell(
                        onTap: () => setState(() { _currentTab = 0; _activeLibraryView = null; }),
                        child: Column(mainAxisSize: MainAxisSize.min, children: [Icon(Icons.home_filled, color: _currentTab == 0 ? Colors.white : Colors.white54), if(_currentTab == 0) const Text("Home", style: TextStyle(color: Colors.white, fontSize: 10))]),
                      ),
                      InkWell(
                        onTap: () => setState(() { _currentTab = 1; _activeLibraryView = null; }),
                        child: Column(mainAxisSize: MainAxisSize.min, children: [Icon(Icons.search, color: _currentTab == 1 ? Colors.white : Colors.white54), if(_currentTab == 1) const Text("Search", style: TextStyle(color: Colors.white, fontSize: 10))]),
                      ),
                      InkWell(
                        onTap: () => setState(() => _currentTab = 2),
                        child: Column(mainAxisSize: MainAxisSize.min, children: [Icon(Icons.library_music, color: _currentTab == 2 ? Colors.white : Colors.white54), if(_currentTab == 2) const Text("Library", style: TextStyle(color: Colors.white, fontSize: 10))]),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        }
      ),
    );
  }
}
