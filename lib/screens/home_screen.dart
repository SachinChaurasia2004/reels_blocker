import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/native_bridge.dart';
import 'permission_screen.dart';

class HomeScreen extends StatefulWidget {
  final SharedPreferences prefs;
  const HomeScreen({super.key, required this.prefs});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen>
    with SingleTickerProviderStateMixin {
  bool _isBlocking = false;
  bool _accessibilityGranted = false;
  bool _overlayGranted = false;
  bool _isLoading = true;
  late AnimationController _pulseController;
  late Animation<double> _pulseAnimation;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat(reverse: true);
    _pulseAnimation = Tween<double>(begin: 0.95, end: 1.05).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );
    _checkPermissionsAndStatus();
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  Future<void> _checkPermissionsAndStatus() async {
    setState(() => _isLoading = true);
    final accessibility = await NativeBridge.isAccessibilityEnabled();
    final overlay = await NativeBridge.isOverlayPermissionGranted();
    final blocking = await NativeBridge.isBlockingActive();
    setState(() {
      _accessibilityGranted = accessibility;
      _overlayGranted = overlay;
      _isBlocking = blocking;
      _isLoading = false;
    });
  }

  Future<void> _toggleBlocking() async {
    if (!_accessibilityGranted || !_overlayGranted) {
      _navigateToPermissions();
      return;
    }
    setState(() => _isLoading = true);
    if (_isBlocking) {
      final success = await NativeBridge.disableBlocking();
      if (success) setState(() => _isBlocking = false);
    } else {
      final success = await NativeBridge.enableBlocking();
      if (success) setState(() => _isBlocking = true);
    }
    setState(() => _isLoading = false);
  }

  void _navigateToPermissions() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => PermissionScreen(
          accessibilityGranted: _accessibilityGranted,
          overlayGranted: _overlayGranted,
          onPermissionsUpdated: _checkPermissionsAndStatus,
        ),
      ),
    );
  }

  bool get _allPermissionsGranted => _accessibilityGranted && _overlayGranted;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: _isLoading
            ? const Center(child: CircularProgressIndicator(color: Color(0xFFE1306C)))
            : RefreshIndicator(
                onRefresh: _checkPermissionsAndStatus,
                color: const Color(0xFFE1306C),
                child: SingleChildScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: Column(
                    children: [
                      const SizedBox(height: 24),
                      _buildHeader(),
                      const SizedBox(height: 40),
                      if (!_allPermissionsGranted) ...[
                        _buildPermissionWarning(),
                        const SizedBox(height: 32),
                      ],
                      _buildMainToggle(),
                      const SizedBox(height: 40),
                      _buildStatusCard(),
                      const SizedBox(height: 24),
                      _buildHowItWorksCard(),
                      const SizedBox(height: 32),
                    ],
                  ),
                ),
              ),
      ),
    );
  }

  Widget _buildHeader() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Row(
          children: [
            Container(
              width: 40, height: 40,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                    colors: [Color(0xFFE1306C), Color(0xFF833AB4)]),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(Icons.block, color: Colors.white, size: 22),
            ),
            const SizedBox(width: 12),
            const Text('Reels Blocker',
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Colors.white)),
          ],
        ),
        IconButton(
          onPressed: _navigateToPermissions,
          icon: const Icon(Icons.settings_outlined, color: Colors.white70),
        ),
      ],
    );
  }

  Widget _buildPermissionWarning() {
    return GestureDetector(
      onTap: _navigateToPermissions,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: const Color(0xFFFF6B35).withOpacity(0.15),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFFFF6B35)),
        ),
        child: Row(
          children: [
            const Icon(Icons.warning_amber_rounded, color: Color(0xFFFF6B35), size: 24),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Permissions Required',
                      style: TextStyle(color: Color(0xFFFF6B35), fontWeight: FontWeight.bold)),
                  Text(
                    '${!_accessibilityGranted ? 'Accessibility ' : ''}${!_overlayGranted ? 'Overlay' : ''} permission needed',
                    style: TextStyle(color: Colors.white.withOpacity(0.7), fontSize: 13),
                  ),
                ],
              ),
            ),
            const Icon(Icons.arrow_forward_ios, color: Color(0xFFFF6B35), size: 16),
          ],
        ),
      ),
    );
  }

  Widget _buildMainToggle() {
    return GestureDetector(
      onTap: _toggleBlocking,
      child: AnimatedBuilder(
        animation: _pulseAnimation,
        builder: (context, child) => Transform.scale(
          scale: _isBlocking ? _pulseAnimation.value : 1.0,
          child: child,
        ),
        child: Stack(
          alignment: Alignment.center,
          children: [
            Container(
              width: 200, height: 200,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: _isBlocking
                      ? const Color(0xFFE1306C).withOpacity(0.3)
                      : Colors.white.withOpacity(0.1),
                  width: 2,
                ),
              ),
            ),
            Container(
              width: 175, height: 175,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: _isBlocking
                      ? const Color(0xFFE1306C).withOpacity(0.5)
                      : Colors.white.withOpacity(0.2),
                  width: 2,
                ),
              ),
            ),
            Container(
              width: 150, height: 150,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: _isBlocking
                      ? [const Color(0xFFE1306C), const Color(0xFF833AB4)]
                      : [const Color(0xFF1E2530), const Color(0xFF151B23)],
                ),
                boxShadow: _isBlocking
                    ? [BoxShadow(color: const Color(0xFFE1306C).withOpacity(0.4), blurRadius: 30, spreadRadius: 5)]
                    : [],
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(_isBlocking ? Icons.block : Icons.play_circle_outline,
                      color: Colors.white, size: 40),
                  const SizedBox(height: 8),
                  Text(_isBlocking ? 'Active' : 'Inactive',
                      style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatusCard() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0xFF161B22),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: _isBlocking
              ? const Color(0xFFE1306C).withOpacity(0.3)
              : Colors.white.withOpacity(0.1),
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          const Text('Instagram Reels',
              style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w600)),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: _isBlocking
                  ? const Color(0xFFE1306C).withOpacity(0.2)
                  : Colors.white.withOpacity(0.1),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              children: [
                Container(
                  width: 8, height: 8,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: _isBlocking ? const Color(0xFFE1306C) : Colors.grey,
                  ),
                ),
                const SizedBox(width: 6),
                Text(
                  _isBlocking ? 'BLOCKED' : 'ALLOWED',
                  style: TextStyle(
                    color: _isBlocking ? const Color(0xFFE1306C) : Colors.grey,
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHowItWorksCard() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0xFF161B22),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withOpacity(0.08)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.info_outline, color: Color(0xFF58A6FF), size: 20),
              SizedBox(width: 8),
              Text('How It Works',
                  style: TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w600)),
            ],
          ),
          const SizedBox(height: 16),
          _buildStep('1', 'Grant Accessibility & Overlay permissions'),
          const SizedBox(height: 10),
          _buildStep('2', 'Tap the circle to enable blocking'),
          const SizedBox(height: 10),
          _buildStep('3', 'Open Instagram → tap Reels → app presses Back automatically'),
          const SizedBox(height: 10),
          _buildStep('4', 'Stay focused and scroll-free!'),
        ],
      ),
    );
  }

  Widget _buildStep(String number, String text) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 24, height: 24,
          decoration: const BoxDecoration(
            shape: BoxShape.circle,
            gradient: LinearGradient(colors: [Color(0xFFE1306C), Color(0xFF833AB4)]),
          ),
          child: Center(
            child: Text(number,
                style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold)),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(text,
              style: TextStyle(color: Colors.white.withOpacity(0.7), fontSize: 13, height: 1.5)),
        ),
      ],
    );
  }
}