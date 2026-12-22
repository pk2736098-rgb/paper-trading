import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'auth.dart';
import 'keep_colors.dart';

String _lastB64 = '';
Uint8List? _lastBytes;

Uint8List? photoBytes() {
  final s = auth.photo;
  if (s.isEmpty) return null;
  if (s != _lastB64) {
    try {
      _lastBytes = base64Decode(s);
      _lastB64 = s;
    } catch (_) {
      return null;
    }
  }
  return _lastBytes;
}

const _ring = BoxDecoration(
  shape: BoxShape.circle,
  gradient: LinearGradient(
      colors: [Color(0xFFFFE9A8), Color(0xFFE0B14A), Color(0xFF8A5A00)]),
);

class HomeAvatar extends StatelessWidget {
  final VoidCallback onTap;
  final double size;
  const HomeAvatar({super.key, required this.onTap, this.size = 36});

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: auth,
        builder: (context, _) {
          final b = photoBytes();
          return GestureDetector(
            onTap: onTap,
            child: KeepColors(
              child: Container(
                width: size,
                height: size,
                padding: const EdgeInsets.all(2),
                decoration: _ring,
                child: ClipOval(
                  child: b == null
                      ? Container(
                          color: const Color(0xFF2B4FB8),
                          alignment: Alignment.center,
                          child: auth.loggedIn
                              ? Text(auth.initial,
                                  style: TextStyle(
                                      fontSize: size * 0.42,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.white))
                              : Icon(Icons.person,
                                  size: size * 0.55, color: Colors.white))
                      : Image.memory(b,
                          fit: BoxFit.cover, gaplessPlayback: true),
                ),
              ),
            ),
          );
        },
      );
}

class ProfileHero extends StatelessWidget {
  final VoidCallback onPhoto;
  const ProfileHero({super.key, required this.onPhoto});

  @override
  Widget build(BuildContext context) {
    final b = photoBytes();
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF2A3350), Color(0xFF0E1322)]),
        border: Border.all(color: const Color(0x55F5C84C), width: 1.2),
        boxShadow: const [
          BoxShadow(
              color: Color(0x33F5C84C), blurRadius: 24, offset: Offset(0, 8)),
          BoxShadow(
              color: Color(0xCC000000), blurRadius: 16, offset: Offset(0, 10)),
        ],
      ),
      child: Column(children: [
        KeepColors(
          child: Container(
            width: 96,
            height: 96,
            padding: const EdgeInsets.all(3),
            decoration: _ring,
            child: ClipOval(
              child: b == null
                  ? Container(
                      color: const Color(0xFF2B4FB8),
                      alignment: Alignment.center,
                      child: Text(auth.initial,
                          style: const TextStyle(
                              fontSize: 36,
                              fontWeight: FontWeight.bold,
                              color: Colors.white)))
                  : Image.memory(b, fit: BoxFit.cover, gaplessPlayback: true),
            ),
          ),
        ),
        const SizedBox(height: 12),
        Text(auth.name,
            style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
        Text(auth.email, style: const TextStyle(color: Colors.grey)),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              gradient: const LinearGradient(
                  colors: [Color(0xFFE0B14A), Color(0xFF9A6B00)])),
          child: const Text('PRO MAX MEMBER',
              style: TextStyle(
                  fontSize: 11,
                  letterSpacing: 1.2,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF2A1C00))),
        ),
        const SizedBox(height: 12),
        Wrap(spacing: 10, children: [
          OutlinedButton.icon(
              onPressed: onPhoto,
              icon: const Icon(Icons.photo_camera_outlined, size: 18),
              label: const Text('Photo badlo')),
          if (auth.photo.isNotEmpty)
            TextButton(
                onPressed: auth.removePhoto, child: const Text('Photo hatao')),
        ]),
      ]),
    );
  }
}
