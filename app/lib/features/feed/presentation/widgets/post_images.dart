import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';

import 'category_visual.dart';

/// Ein Bild eines Foto-Beitrags: Web-Adresse, lokale Datei (beim Upload)
/// oder in der Demo ein Platzhalter (`demo-photo:<kategorie>:<nr>`).
class PostImage extends StatelessWidget {
  const PostImage({required this.src, this.fit = BoxFit.cover, super.key});

  final String src;
  final BoxFit fit;

  @override
  Widget build(BuildContext context) {
    if (src.startsWith('demo-photo:')) {
      final parts = src.split(':');
      return _DemoPhoto(
        slug: parts.length > 1 ? parts[1] : null,
        index: parts.length > 2 ? int.tryParse(parts[2]) ?? 0 : 0,
      );
    }
    final fallback = const ColoredBox(color: Colors.black26);
    if (kIsWeb || src.startsWith('http')) {
      return Image.network(src, fit: fit, errorBuilder: (_, _, _) => fallback);
    }
    return Image.file(File(src), fit: fit, errorBuilder: (_, _, _) => fallback);
  }
}

class _DemoPhoto extends StatelessWidget {
  const _DemoPhoto({required this.slug, required this.index});

  final String? slug;
  final int index;

  @override
  Widget build(BuildContext context) {
    const aligns = [
      Alignment.center,
      Alignment(-0.4, -0.2),
      Alignment(0.45, 0.1),
      Alignment(0, -0.35),
    ];
    final colors = categoryGradient(slug);
    final shift = index.isEven ? colors : colors.reversed.toList();
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: index % 3 == 0 ? Alignment.topLeft : Alignment.topRight,
          end: index % 3 == 0 ? Alignment.bottomRight : Alignment.bottomLeft,
          colors: shift,
        ),
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          Align(
            alignment: aligns[index % aligns.length],
            child: Icon(
              categoryIcon(slug),
              color: Colors.white70,
              size: 110.0 + (index % 3) * 20,
            ),
          ),
        ],
      ),
    );
  }
}

/// Mehrere Bilder zum seitlichen Durchwischen, mit Punkten und Zähler.
class PostCarousel extends StatefulWidget {
  const PostCarousel({
    required this.images,
    this.fit = BoxFit.cover,
    this.dotsBottom = 12,
    this.counterTop = 12,
    this.onPage,
    super.key,
  });

  final List<String> images;
  final BoxFit fit;
  final double dotsBottom;
  final double counterTop;
  final ValueChanged<int>? onPage;

  @override
  State<PostCarousel> createState() => _PostCarouselState();
}

class _PostCarouselState extends State<PostCarousel> {
  final _pages = PageController();
  var _index = 0;

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final n = widget.images.length;
    return Stack(
      fit: StackFit.expand,
      children: [
        // Auch mit Maus/Trackpad wischbar (Web, Desktop)
        ScrollConfiguration(
          behavior: ScrollConfiguration.of(context)
              .copyWith(dragDevices: PointerDeviceKind.values.toSet()),
          child: PageView.builder(
            key: const Key('post-carousel'),
            controller: _pages,
            itemCount: n,
            onPageChanged: (i) {
              setState(() => _index = i);
              widget.onPage?.call(i);
            },
            itemBuilder: (_, i) =>
                PostImage(src: widget.images[i], fit: widget.fit),
          ),
        ),
        if (n > 1) ...[
          Positioned(
            top: widget.counterTop,
            right: 12,
            child: IgnorePointer(
              child: Container(
                key: const Key('post-counter'),
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: Colors.black54,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  '${_index + 1}/$n',
                  style: const TextStyle(color: Colors.white, fontSize: 12),
                ),
              ),
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: widget.dotsBottom,
            child: IgnorePointer(
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (var i = 0; i < n; i++)
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      margin: const EdgeInsets.symmetric(horizontal: 3),
                      width: i == _index ? 8 : 6,
                      height: i == _index ? 8 : 6,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: i == _index ? Colors.white : Colors.white54,
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }
}
