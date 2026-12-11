import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../../core/live/live_languages.dart';
import '../../core/session/auth_session.dart';
import 'auth_widgets.dart';

class LanguageOnboardingScreen extends StatefulWidget {
  const LanguageOnboardingScreen({super.key});

  @override
  State<LanguageOnboardingScreen> createState() => _LanguageOnboardingScreenState();
}

class _LanguageOnboardingScreenState extends State<LanguageOnboardingScreen> {
  static const _purple = Color(0xFF8A2DDC);

  static const _options = <({String code, String title, String subtitle})>[
    (code: 'en', title: 'English', subtitle: 'English'),
    (code: 'es', title: 'Spanish', subtitle: 'Español'),
    (code: 'fr', title: 'French', subtitle: 'Français'),
    (code: 'zh', title: 'Mandarin', subtitle: '中文 (普通话)'),
  ];

  String? _selected;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final existing = normalizeLiveLang(AuthSession.instance.user?.language);
    if (existing.isNotEmpty) {
      _selected = existing;
    } else {
      final deviceLang = normalizeLiveLang(ui.PlatformDispatcher.instance.locale.languageCode);
      if (deviceLang.isNotEmpty) {
        _selected = deviceLang;
      }
    }
  }

  Future<void> _continue() async {
    final choice = _selected;
    if (choice == null || choice.isEmpty || _saving) return;
    setState(() => _saving = true);
    try {
      await AuthSession.instance.saveProfile(language: choice);
      if (!mounted) return;
      Navigator.pushNamedAndRemoveUntil(context, '/home', (r) => false);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(authErrorMessage(e))),
      );
      setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      child: Scaffold(
        backgroundColor: Colors.white,
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 32, 24, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'Choose your primary language',
                  style: TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF0A0A0A),
                    letterSpacing: -0.4,
                  ),
                ),
                const SizedBox(height: 10),
                const Text(
                  'Used for live AI captions and voice translation when you host or watch streams. You can change this anytime in Edit Profile.',
                  style: TextStyle(
                    fontSize: 15,
                    height: 1.45,
                    color: Color(0xFF555555),
                  ),
                ),
                const SizedBox(height: 28),
                Expanded(
                  child: ListView.separated(
                    itemCount: _options.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 12),
                    itemBuilder: (_, index) {
                      final opt = _options[index];
                      final isSelected = _selected == opt.code;
                      return Material(
                        color: isSelected ? const Color(0xFFF6EEFD) : const Color(0xFFF7F7F8),
                        borderRadius: BorderRadius.circular(16),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(16),
                          onTap: _saving ? null : () => setState(() => _selected = opt.code),
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 18),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color: isSelected ? _purple : const Color(0xFFE6E6EA),
                                width: isSelected ? 2 : 1,
                              ),
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        opt.title,
                                        style: TextStyle(
                                          fontSize: 17,
                                          fontWeight: FontWeight.w600,
                                          color: isSelected ? _purple : const Color(0xFF0A0A0A),
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        opt.subtitle,
                                        style: const TextStyle(
                                          fontSize: 13.5,
                                          color: Color(0xFF666666),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Icon(
                                  isSelected ? Icons.check_circle_rounded : Icons.radio_button_unchecked_rounded,
                                  color: isSelected ? _purple : const Color(0xFFB5B5BE),
                                  size: 24,
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 16),
                AuthPurpleButton(
                  label: _saving ? 'Saving…' : 'Continue',
                  onPressed: (_selected == null || _saving) ? null : _continue,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
