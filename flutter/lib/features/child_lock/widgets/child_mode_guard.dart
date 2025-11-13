import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:tr_cate_ecd_academy/features/child_lock/child_lock_service.dart';

class ChildModeGuard extends StatelessWidget {
  const ChildModeGuard({
    super.key,
    required this.child,
    required this.onRequestExit,
  });

  final Widget child;
  final VoidCallback onRequestExit;

  @override
  Widget build(BuildContext context) {
    return Consumer<ChildLockService>(
      builder: (context, childLock, _) {
        if (!childLock.isChildModeEnabled) {
          return child;
        }

        return Stack(
          fit: StackFit.expand,
          children: [
            child,
            IgnorePointer(
              ignoring: true,
              child: Align(
                alignment: Alignment.topCenter,
                child: Container(
                  margin: const EdgeInsets.only(top: 16),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  decoration: BoxDecoration(
                    color: Colors.black.withOpacity(0.6),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: const Text(
                    'Child Mode Active',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
            ),
            IgnorePointer(
              ignoring: true,
              child: Align(
                alignment: Alignment.bottomCenter,
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 24),
                  child: Text(
                    'Parents: Long-press the glowing corner to exit.',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: Colors.white,
                          shadows: const [
                            Shadow(
                              blurRadius: 4,
                              color: Colors.black54,
                            ),
                          ],
                        ),
                  ),
                ),
              ),
            ),
            Align(
              alignment: Alignment.bottomRight,
              child: GestureDetector(
                onLongPress: onRequestExit,
                behavior: HitTestBehavior.opaque,
                child: Container(
                  margin: const EdgeInsets.all(16),
                  width: 120,
                  height: 120,
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.08),
                    borderRadius: BorderRadius.circular(60),
                    border: Border.all(
                      color: Colors.white.withOpacity(0.4),
                      width: 2,
                    ),
                    boxShadow: const [
                      BoxShadow(
                        color: Colors.white24,
                        blurRadius: 16,
                        spreadRadius: 4,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

