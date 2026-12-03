import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../atlas_controller.dart';
import '../data/models.dart';
import 'states.dart';
import 'style.dart';

class Feed extends StatelessWidget {
  const Feed({
    required this.atlas,
    required this.onOpen,
    required this.onConnect,
    super.key,
  });
  final AtlasController atlas;
  final ValueChanged<CatCardData> onOpen;
  final VoidCallback onConnect;

  @override
  Widget build(BuildContext context) {
    final cat = atlas.cat;
    const inset = EdgeInsets.fromLTRB(18, 6, 18, 8);
    if (cat == null) {
      return PageWidth(
        child: ListView(
          padding: inset,
          children: [
            StatePanel(
              loading: 'Ищем кота…',
              error: atlas.feedError,
              onRetry: atlas.retryFeed,
              onConnect:
                  atlas.feedError == Trouble.access ||
                      (atlas.api.key.isEmpty &&
                          atlas.feedError == Trouble.breed)
                  ? onConnect
                  : null,
            ),
          ],
        ),
      );
    }
    final scale = MediaQuery.textScalerOf(context).scale(16) / 16;
    final actions = _VoteActions(onVote: (like) => atlas.vote(cat, like: like));
    Widget card(double height) => _SwipeCard(
      key: ObjectKey(cat),
      cat: cat,
      height: height,
      onDetails: () => onOpen(cat),
      onVote: (like) => atlas.vote(cat, like: like),
    );
    return PageWidth(
      child: LayoutBuilder(
        builder: (context, box) {
          if (box.maxHeight < 135 + 40 * scale) {
            return ListView(padding: inset, children: [card(190), actions]);
          }
          return Padding(
            padding: inset,
            child: Column(
              children: [
                Expanded(
                  child: LayoutBuilder(
                    builder: (context, space) {
                      final height = math.min(
                        space.maxWidth * 1.35,
                        (space.maxHeight - 99 * scale).clamp(150.0, 590.0),
                      );
                      return SingleChildScrollView(child: card(height));
                    },
                  ),
                ),
                actions,
              ],
            ),
          );
        },
      ),
    );
  }
}

class _VoteActions extends StatelessWidget {
  const _VoteActions({required this.onVote});
  final ValueChanged<bool> onVote;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 10, bottom: 3),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        LayoutBuilder(
          builder: (context, space) {
            final scale = MediaQuery.textScalerOf(context).scale(16) / 16;
            final compact = space.maxWidth / scale < 285;
            Widget label(IconData icon, String text) => compact
                ? Tooltip(
                    message: text,
                    child: Icon(icon, semanticLabel: text),
                  )
                : Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(icon, size: 20),
                      const SizedBox(width: 7),
                      Flexible(child: Text(text)),
                    ],
                  );
            final skip = Marker(
              'dislike_button',
              child: OutlinedButton(
                onPressed: () => onVote(false),
                style: OutlinedButton.styleFrom(backgroundColor: sheet),
                child: label(Icons.close_rounded, 'Пропустить'),
              ),
            );
            final like = Marker(
              'like_button',
              child: FilledButton(
                onPressed: () => onVote(true),
                style: FilledButton.styleFrom(backgroundColor: rust),
                child: label(Icons.favorite_rounded, 'Нравится'),
              ),
            );
            return Row(
              children: [
                Expanded(child: skip),
                const SizedBox(width: 10),
                Expanded(child: like),
              ],
            );
          },
        ),
        const SizedBox(height: 8),
        const Text(
          'Влево — пропуск, вправо — лайк',
          textAlign: TextAlign.center,
          style: TextStyle(color: muted, fontSize: 13),
        ),
      ],
    ),
  );
}

class _SwipeCard extends StatefulWidget {
  const _SwipeCard({
    required this.cat,
    required this.height,
    required this.onDetails,
    required this.onVote,
    super.key,
  });
  final CatCardData cat;
  final double height;
  final VoidCallback onDetails;
  final ValueChanged<bool> onVote;
  @override
  State<_SwipeCard> createState() => _SwipeCardState();
}

class _SwipeCardState extends State<_SwipeCard> {
  double _drag = 0;
  bool _touching = false;

  void _end(double velocity, double width) {
    final enough =
        _drag.abs() > width * .20 ||
        (_drag.abs() > 20 &&
            velocity.abs() > 750 &&
            velocity.sign == _drag.sign);
    if (enough) {
      widget.onVote(_drag > 0);
      return;
    }
    setState(() {
      _touching = false;
      _drag = 0;
    });
  }

  @override
  Widget build(BuildContext context) {
    final record = widget.cat.record;
    final reduced = MediaQuery.disableAnimationsOf(context);
    return LayoutBuilder(
      builder: (context, box) => Marker(
        'cat_card',
        child: GestureDetector(
          onHorizontalDragStart: (_) => setState(() => _touching = true),
          onHorizontalDragUpdate: (d) => setState(
            () => _drag = (_drag + d.delta.dx).clamp(
              -box.maxWidth * .45,
              box.maxWidth * .45,
            ),
          ),
          onHorizontalDragEnd: (d) =>
              _end(d.primaryVelocity ?? 0, box.maxWidth),
          onHorizontalDragCancel: () => setState(() {
            _touching = false;
            _drag = 0;
          }),
          child: TweenAnimationBuilder<double>(
            tween: Tween(end: _drag),
            duration: (_touching || reduced)
                ? Duration.zero
                : const Duration(milliseconds: 170),
            curve: Curves.easeOut,
            builder: (context, offset, child) => Transform.translate(
              offset: Offset(reduced ? 0 : offset * .42, 0),
              child: Transform.rotate(
                angle: reduced ? 0 : offset / box.maxWidth * .12,
                child: child,
              ),
            ),
            child: Material(
              color: sheet,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(23),
                side: const BorderSide(color: rule),
              ),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: widget.onDetails,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Semantics(
                      button: true,
                      label: 'Открыть профиль, ${record.breed.name}',
                      child: Stack(
                        children: [
                          Hero(
                            tag: 'cat-photo-${record.id}',
                            child: CatPhoto(widget.cat, height: widget.height),
                          ),
                          if (_drag.abs() > 12)
                            Positioned(
                              top: 16,
                              left: _drag > 0 ? 16 : null,
                              right: _drag < 0 ? 16 : null,
                              child: ExcludeSemantics(
                                child: DecoratedBox(
                                  decoration: BoxDecoration(
                                    color: _drag > 0 ? rust : ink,
                                    borderRadius: BorderRadius.circular(30),
                                  ),
                                  child: Padding(
                                    padding: const EdgeInsets.all(12),
                                    child: Icon(
                                      _drag > 0 ? Icons.favorite : Icons.close,
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(18, 15, 14, 16),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                if (record.breed.origin.isNotEmpty) ...[
                                  Row(
                                    children: [
                                      const Icon(
                                        Icons.place_outlined,
                                        size: 16,
                                        color: muted,
                                      ),
                                      const SizedBox(width: 4),
                                      Expanded(
                                        child: Text(
                                          record.breed.origin,
                                          style: const TextStyle(
                                            color: muted,
                                            fontSize: 13,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 4),
                                ],
                                Marker(
                                  'cat_breed_name',
                                  child: Text(
                                    record.breed.name,
                                    style: titleStyle(33),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          const DecoratedBox(
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: sage,
                            ),
                            child: Padding(
                              padding: EdgeInsets.all(10),
                              child: Icon(
                                Icons.arrow_outward_rounded,
                                color: ink,
                                size: 22,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class CatPhoto extends StatelessWidget {
  const CatPhoto(this.cat, {required this.height, super.key});
  final CatCardData cat;
  final double height;
  @override
  Widget build(BuildContext context) => Image.memory(
    cat.bytes,
    width: double.infinity,
    height: height,
    fit: BoxFit.cover,
    alignment: const Alignment(0, -.18),
    cacheWidth: 1200,
    excludeFromSemantics: true,
    errorBuilder: (_, _, _) => SizedBox(
      height: height,
      child: const Center(child: Text('Не удалось показать фото')),
    ),
  );
}
