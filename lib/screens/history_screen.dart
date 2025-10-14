// ignore_for_file: deprecated_member_use, use_build_context_synchronously, unused_element_parameter, unnecessary_brace_in_string_interps

import 'dart:ui' show ImageFilter;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';

import 'package:image_duplication_mobile_ui/utils/colours.dart';
import 'package:image_duplication_mobile_ui/utils/routes.dart';

import 'package:image_duplication_mobile_ui/state_management/user_provider.dart';
import 'package:image_duplication_mobile_ui/state_management/history_provider.dart';
import 'package:image_duplication_mobile_ui/api/api_client.dart';
import 'package:image_duplication_mobile_ui/api/apis.dart';

class HistoryScreen extends StatelessWidget {
  const HistoryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final userId = context.select<UserProvider, int?>((u) => u.userId) ?? 0;

    return ChangeNotifierProvider<HistoryProvider>(
      create: (_) {
        final p = HistoryProvider(api: ApiClient(), userId: userId);
        p.load();
        return p;
      },
      child: const _HistoryView(),
    );
  }
}

class _HistoryView extends StatefulWidget {
  const _HistoryView({super.key});

  @override
  State<_HistoryView> createState() => _HistoryViewState();
}

class _HistoryViewState extends State<_HistoryView> {
  int _current = 1; // history tab
  final df = DateFormat('dd MMM yyyy • hh:mm a');

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final args = ModalRoute.of(context)?.settings.arguments;
    if (args is Map && args['refresh'] == true) {
      Future.microtask(() => context.read<HistoryProvider>().load(force: true));
    }
  }

  Future<bool> _handleBack() async {
    Navigator.of(context).pushNamedAndRemoveUntil(R.home, (route) => false);
    return false;
  }

  void _onNavTap(int i) {
    if (i == _current) return;
    setState(() => _current = i);
    if (i == 0) {
      Navigator.of(context).pushNamedAndRemoveUntil(R.home, (r) => false);
    } else if (i == 2) {
      Navigator.pushReplacementNamed(context, R.settings);
    } else if (i == 3) {
      Navigator.pushReplacementNamed(context, R.profile);
    }
  }

  void _openFullScreen(HistoryItem it) {
    showDialog(
      context: context,
      barrierColor: Colors.black.withOpacity(0.6),
      builder: (_) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.all(16),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: Stack(
            children: [
              BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
                child: const SizedBox.expand(),
              ),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.08),
                  border: Border.all(color: Colors.white24),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: AspectRatio(
                  aspectRatio: 3 / 4,
                  child: _hasRenderable(it)
                      ? _netImg(_resolveImageUrl(it), fit: BoxFit.contain)
                      : const Center(child: Icon(Icons.image, color: Colors.white70, size: 64)),
                ),
              ),
              Positioned(
                top: 6,
                right: 6,
                child: IconButton(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close_rounded, color: Colors.white),
                ),
              )
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final p = context.watch<HistoryProvider>();

    return WillPopScope(
      onWillPop: _handleBack,
      child: Scaffold(
        backgroundColor: AppColours.outerDark,
        body: SafeArea(
          child: Center(
            child: Container(
              width: size.width,
              height: size.height,
              decoration: BoxDecoration(
                color: AppColours.innerDark,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Stack(
                children: [
                  ClipPath(
                    clipper: _TopLeftGapDiagonalClipperHistory(),
                    child: Container(color: AppColours.accent),
                  ),
                  Column(
                    children: [
                      // Header
                      Padding(
                        padding: const EdgeInsets.fromLTRB(20, 10, 20, 0),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            const SizedBox(width: 6),
                            const Expanded(
                              child: Text(
                                'HISTORY',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 20,
                                  fontWeight: FontWeight.w800,
                                  fontFamily: 'Rakkas',
                                ),
                              ),
                            ),
                            PopupMenuButton<String>(
                              onSelected: (String selected) => p.sortCriteria = selected,
                              icon: const Icon(Icons.sort, color: Colors.white),
                              color: AppColours.innerDark,
                              itemBuilder: (BuildContext context) {
                                return ['Name', 'Date', 'Newest']
                                    .map((value) => PopupMenuItem(
                                          value: value,
                                          child: Text(
                                            'Sort by $value',
                                            style: const TextStyle(color: Colors.white),
                                          ),
                                        ))
                                    .toList();
                              },
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 8),

                      // Body
                      Expanded(
                        child: RefreshIndicator(
                          color: Colors.white,
                          backgroundColor: AppColours.innerDark,
                          onRefresh: () => context.read<HistoryProvider>().load(force: true),
                          child: Builder(
                            builder: (_) {
                              if (p.loading && p.items.isEmpty) {
                                return const _CenteredProgress();
                              }
                              if (p.errorMessage != null && p.items.isEmpty) {
                                return _ErrorView(
                                  message: p.errorMessage!,
                                  onRetry: () => p.load(force: true),
                                );
                              }
                              if (p.items.isEmpty) {
                                return const _EmptyView();
                              }
                              return ListView.separated(
                                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                                itemCount: p.items.length,
                                separatorBuilder: (_, __) => const SizedBox(height: 12),
                                itemBuilder: (context, index) {
                                  final it = p.items[index];
                                  final localText = df.format(it.uploadedAt.toLocal());

                                  return _HistoryGlassTile(
                                    item: it,
                                    dateText: localText,
                                    onPreviewTap: () => _openFullScreen(it),
                                    onTap: () => setState(() => it.expanded = !it.expanded),
                                    onMenu: (sel) async {
                                      if (sel == 'open') _openFullScreen(it);
                                      if (sel == 'delete') {
                                        p.removeAt(index);
                                        ScaffoldMessenger.of(context).showSnackBar(
                                          const SnackBar(content: Text('Deleted (local)')),
                                        );
                                      }
                                      if (sel == 'share') {
                                        ScaffoldMessenger.of(context).showSnackBar(
                                          const SnackBar(content: Text('Share coming soon')),
                                        );
                                      }
                                    },
                                  );
                                },
                              );
                            },
                          ),
                        ),
                      ),

                      // Nav
                      _FrostNavBarHistory(currentIndex: _current, onTap: _onNavTap),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// ===== URL + image helpers (trust `image_file`) =====

bool _hasRenderable(HistoryItem it) {
  final raw = (it.imageUrl ?? '').trim();
  // We need at least a path with a slash (server gives `/images/...`)
  return raw.isNotEmpty && raw.contains('/');
}

String _resolveImageUrl(HistoryItem it) {
  // Prefer server-provided `imageUrl` (may be absolute or relative)
  String raw = (it.imageUrl ?? '').trim();
  if (raw.isEmpty) return '';

  // 1) Absolute → return as-is (do NOT de-dupe "/images/images/")
  if (raw.startsWith('http://') || raw.startsWith('https://')) {
    return _normalizeAbsolute(raw);
  }

  // 2) Ensure leading slash for relative paths
  if (!raw.startsWith('/')) raw = '/$raw';

  // 3) Enforce "/images/images/..." root
  if (raw.startsWith('/images/images/')) {
    // already correct
  } else if (raw.startsWith('/images/')) {
    // upgrade single "images" to the required double segment
    raw = raw.replaceFirst('/images/', '/images/images/');
  } else {
    // general case: mount under /images/images
    raw = '/images/images$raw';
  }

  // 4) Collapse accidental multiple slashes (safe; keeps "images/images")
  raw = raw.replaceAll(RegExp(r'/{2,}'), '/');

  final base = ApiConfig.baseUrl.replaceAll(RegExp(r'/+$'), '');
  return '$base$raw';
}

String _normalizeAbsolute(String url) {
  // Server intentionally exposes "/images/images/...".
  // Do NOT alter that; just trim and return.
  return url.trim();
}

Image _netImg(String absoluteUrl, {BoxFit fit = BoxFit.cover}) {
  if (absoluteUrl.isEmpty) {
    return const Image(
      image: AssetImage(''), // will never render; handled by caller _hasRenderable
      errorBuilder: null,
    );
  }
  final headers = ApiConfig.defaultHeaders();
  final cb = DateTime.now().millisecondsSinceEpoch;
  final url = absoluteUrl.contains('?') ? '$absoluteUrl&cb=$cb' : '$absoluteUrl?cb=$cb';

  return Image(
    image: NetworkImage(url, headers: headers),
    fit: fit,
    loadingBuilder: (c, w, p) => p == null ? w : const Center(child: CircularProgressIndicator(strokeWidth: 2)),
    errorBuilder: (c, e, s) => const Center(child: Icon(Icons.broken_image, color: Colors.white70)),
  );
}

/// ====== TILE WIDGET ======
class _HistoryGlassTile extends StatelessWidget {
  const _HistoryGlassTile({
    required this.item,
    required this.dateText,
    required this.onTap,
    required this.onPreviewTap,
    required this.onMenu,
  });

  final HistoryItem item;
  final String dateText;
  final VoidCallback onTap;
  final VoidCallback onPreviewTap;
  final void Function(String sel) onMenu;

  @override
  Widget build(BuildContext context) {
    final kb = (item.sizeBytes / 1024).toStringAsFixed(0);
    final canShow = _hasRenderable(item);

    final Widget thumb = canShow
        ? _netImg(_resolveImageUrl(item))
        : const Icon(Icons.image_outlined, color: Colors.white70);

    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
        child: InkWell(
          onTap: onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 160),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.12),
              border: Border.all(color: Colors.white24),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    // thumbnail
                    ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: Container(
                        width: 46,
                        height: 46,
                        color: Colors.white.withOpacity(0.06),
                        child: thumb,
                      ),
                    ),
                    const SizedBox(width: 12),
                    // title + meta
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            item.fileName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 15,
                              fontFamily: 'Roboto',
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '$dateText • ${item.mime} • ${kb} KB',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Colors.white70,
                              fontSize: 12,
                              fontFamily: 'Times',
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    PopupMenuButton<String>(
                      color: const Color(0xFF2A2F2B),
                      onSelected: onMenu,
                      itemBuilder: (_) => const [
                        PopupMenuItem(
                          value: 'open',
                          child: Text('Open', style: TextStyle(color: Colors.white)),
                        ),
                        PopupMenuItem(
                          value: 'share',
                          child: Text('Share', style: TextStyle(color: Colors.white)),
                        ),
                        PopupMenuItem(
                          value: 'delete',
                          child: Text('Delete', style: TextStyle(color: Colors.white)),
                        ),
                      ],
                      icon: const Icon(Icons.more_vert_rounded, color: Colors.white70),
                    ),
                  ],
                ),

                // expanded details
                if (item.expanded) ...[
                  const SizedBox(height: 10),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // bigger preview
                      GestureDetector(
                        onTap: onPreviewTap,
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: Container(
                            width: 110,
                            height: 110,
                            color: Colors.white.withOpacity(0.06),
                            child: canShow
                                ? _netImg(_resolveImageUrl(item), fit: BoxFit.cover)
                                : const Center(child: Icon(Icons.image, color: Colors.white70, size: 36)),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      // details
                      Expanded(
                        child: DefaultTextStyle(
                          style: const TextStyle(color: Colors.white, fontFamily: 'Roboto'),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _kv('Uploaded', dateText),
                              _kv('File name', item.fileName),
                              _kv('Type', item.mime),
                              if (kb != '0') _kv('Size', '$kb KB'),
                              if (item.school.isNotEmpty) _kv('School', item.school),
                              if (item.meta != null) ...item.meta!.entries.map((e) => _kv(e.key, '${e.value}')),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _kv(String k, String v) => Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: RichText(
          text: TextSpan(
            text: '$k: ',
            style: const TextStyle(
              fontWeight: FontWeight.w600,
              color: Colors.white70,
              fontSize: 12.5,
              fontFamily: 'Roboto',
            ),
            children: [
              TextSpan(
                text: v,
                style: const TextStyle(
                  fontWeight: FontWeight.w400,
                  color: Colors.white,
                  fontSize: 12.5,
                  fontFamily: 'Roboto',
                ),
              ),
            ],
          ),
        ),
      );
}

/// ===== Bottom nav (kept your style) =====
class _FrostNavBarHistory extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onTap;
  const _FrostNavBarHistory({required this.currentIndex, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: const BorderRadius.vertical(bottom: Radius.circular(8)),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
        child: Container(
          height: 58,
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.06),
            border: const Border(top: BorderSide(color: Colors.white24)),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _NavItemH(icon: Icons.home_rounded, index: 0, current: currentIndex, onTap: onTap),
              _NavItemH(icon: Icons.history_rounded, index: 1, current: currentIndex, onTap: onTap),
              _NavItemH(icon: Icons.settings_rounded, index: 2, current: currentIndex, onTap: onTap),
              _NavItemH(icon: Icons.person_rounded, index: 3, current: currentIndex, onTap: onTap),
            ],
          ),
        ),
      ),
    );
  }
}

class _NavItemH extends StatelessWidget {
  final IconData icon;
  final int index;
  final int current;
  final ValueChanged<int> onTap;
  const _NavItemH({required this.icon, required this.index, required this.current, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final active = current == index;
    return GestureDetector(
      onTap: () => onTap(index),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: active ? Colors.white.withOpacity(0.14) : Colors.transparent,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Icon(icon, size: 26, color: active ? Colors.white : Colors.white70),
      ),
    );
  }
}

class _TopLeftGapDiagonalClipperHistory extends CustomClipper<Path> {
  @override
  Path getClip(Size size) {
    final path = Path();
    path.moveTo(size.width * 0.89, 0);
    path.lineTo(size.width, 0);
    path.lineTo(size.width * 0.89, size.height);
    path.lineTo(0, size.height);
    path.close();
    return path;
  }

  @override
  bool shouldReclip(covariant CustomClipper<Path> oldClipper) => false;
}

class _CenteredProgress extends StatelessWidget {
  const _CenteredProgress();
  @override
  Widget build(BuildContext context) =>
      const Center(child: SizedBox(height: 32, width: 32, child: CircularProgressIndicator(strokeWidth: 2)));
}

class _EmptyView extends StatelessWidget {
  const _EmptyView();
  @override
  Widget build(BuildContext context) =>
      const Center(child: Text('No images yet', style: TextStyle(color: Colors.white70)));
}

class _ErrorView extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;
  const _ErrorView({required this.message, required this.onRetry});
  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Icon(Icons.error_outline, color: Colors.white70),
            const SizedBox(height: 8),
            Text(message, textAlign: TextAlign.center, style: const TextStyle(color: Colors.white70)),
            const SizedBox(height: 12),
            ElevatedButton(onPressed: onRetry, child: const Text('Retry')),
          ]),
        ),
      );
}
