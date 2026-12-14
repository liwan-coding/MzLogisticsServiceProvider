import 'package:flutter/material.dart';

import '../../core/utils/breakpoints.dart';

class AppPage extends StatelessWidget {
  const AppPage({
    super.key,
    required this.child,
    this.physics,
    this.edgeToEdge = false,
  });

  final Widget child;
  final ScrollPhysics? physics;
  /// When true, skip horizontal/top page padding (Home gradient header owns edges).
  final bool edgeToEdge;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final cap = Breakpoints.contentMaxWidth(context);
        final width = constraints.maxWidth < cap ? constraints.maxWidth : cap;
        // Explicit zero so MediaQuery padding (floating glass nav clearance)
        // is not stacked on top of [Breakpoints.pagePadding].
        return ListView(
          primary: true,
          physics: physics,
          padding: EdgeInsets.zero,
          children: [
            Align(
              alignment: Alignment.topCenter,
              child: SizedBox(
                width: width,
                child: edgeToEdge
                    ? child
                    : Padding(
                        padding: Breakpoints.pagePadding(context),
                        child: child,
                      ),
              ),
            ),
          ],
        );
      },
    );
  }
}
