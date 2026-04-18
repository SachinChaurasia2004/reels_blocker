import 'package:flutter/material.dart';
import '../services/native_bridge.dart';

class PermissionScreen extends StatefulWidget {
  final bool accessibilityGranted;
  final bool overlayGranted;
  final VoidCallback onPermissionsUpdated;

  const PermissionScreen({
    super.key,
    required this.accessibilityGranted,
    required this.overlayGranted,
    required this.onPermissionsUpdated,
  });

  @override
  State<PermissionScreen> createState() => _PermissionScreenState();
}

class _PermissionScreenState extends State<PermissionScreen>
    with WidgetsBindingObserver {
  late bool _accessibilityGranted;
  late bool _overlayGranted;
  bool _isChecking = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _accessibilityGranted = widget.accessibilityGranted;
    _overlayGranted = widget.overlayGranted;
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && mounted) {
      _refreshStatus();
    }
  }

  Future<void> _refreshStatus() async {
    if (_isChecking) return;
    setState(() => _isChecking = true);
    final accessibility = await NativeBridge.isAccessibilityEnabled();
    final overlay = await NativeBridge.isOverlayPermissionGranted();
    if (!mounted) return;
    setState(() {
      _accessibilityGranted = accessibility;
      _overlayGranted = overlay;
      _isChecking = false;
    });
    widget.onPermissionsUpdated();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0D1117),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0D1117),
        foregroundColor: Colors.white,
        title: const Text(
          'Permissions',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        actions: [
          IconButton(
            onPressed: _refreshStatus,
            icon: _isChecking
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Color(0xFFE1306C),
                    ),
                  )
                : const Icon(Icons.refresh),
          ),
        ],
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              _buildPermissionTile(
                icon: Icons.accessibility_new,
                title: 'Accessibility Service',
                description:
                    'Detects when Instagram Reels is open and automatically presses Back to close it.',
                isGranted: _accessibilityGranted,
                onTap: () async {
                  await NativeBridge.openAccessibilitySettings();
                },
              ),
              const SizedBox(height: 16),
              _buildPermissionTile(
                icon: Icons.layers_outlined,
                title: 'Display Over Other Apps',
                description:
                    'Shows a "Reels Blocked" banner on top of Instagram when Reels is detected.',
                isGranted: _overlayGranted,
                onTap: () async {
                  await NativeBridge.openOverlaySettings();
                },
              ),
              const Spacer(),
              if (_accessibilityGranted && _overlayGranted) _buildAllDoneCard(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPermissionTile({
    required IconData icon,
    required String title,
    required String description,
    required bool isGranted,
    required VoidCallback onTap,
  }) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0xFF161B22),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isGranted
              ? const Color(0xFF2EA043).withOpacity(0.5)
              : Colors.white.withOpacity(0.1),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: isGranted
                      ? const Color(0xFF2EA043).withOpacity(0.2)
                      : Colors.white.withOpacity(0.05),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  isGranted ? Icons.check : icon,
                  color: isGranted ? const Color(0xFF2EA043) : Colors.white54,
                  size: 22,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w600,
                        fontSize: 15,
                      ),
                    ),
                    Text(
                      isGranted ? 'Granted ✓' : 'Not granted',
                      style: TextStyle(
                        color: isGranted
                            ? const Color(0xFF2EA043)
                            : Colors.white38,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            description,
            style: TextStyle(
              color: Colors.white.withOpacity(0.55),
              fontSize: 13,
              height: 1.5,
            ),
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: isGranted ? null : onTap,
              style: ElevatedButton.styleFrom(
                backgroundColor: isGranted
                    ? const Color(0xFF2EA043).withOpacity(0.2)
                    : const Color(0xFFE1306C),
                foregroundColor: Colors.white,
                disabledBackgroundColor: const Color(
                  0xFF2EA043,
                ).withOpacity(0.2),
                disabledForegroundColor: const Color(0xFF2EA043),
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                elevation: 0,
              ),
              child: Text(
                isGranted ? 'Permission Granted' : 'Grant Permission',
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAllDoneCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0xFF2EA043).withOpacity(0.15),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFF2EA043).withOpacity(0.5)),
      ),
      child: Column(
        children: [
          const Icon(Icons.check_circle, color: Color(0xFF2EA043), size: 40),
          const SizedBox(height: 12),
          const Text(
            'All Set!',
            style: TextStyle(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'All permissions granted. Go back and enable the blocker!',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Colors.white.withOpacity(0.6),
              fontSize: 13,
            ),
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: () => Navigator.pop(context),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF2EA043),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                elevation: 0,
              ),
              child: const Text(
                'Go Back',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
