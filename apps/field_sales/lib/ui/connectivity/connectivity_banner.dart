import 'package:field_sales/constants/app_string.dart';
import 'package:field_sales/ui/connectivity/bloc/connectivity_bloc.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class ConnectivityBanner extends StatelessWidget {
  const ConnectivityBanner({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<ConnectivityBloc, ConnectivityState>(
      builder: (context, state) {
        final isOffline = state.status == ConnectivityStatus.offline;
        final isBackOnline = state.status == ConnectivityStatus.backOnline;
        final showBanner = isOffline || isBackOnline;

        return Column(
          children: [
            AnimatedSize(
              duration: const Duration(milliseconds: 250),
              child: showBanner
                  ? _Bar(
                      color: isOffline
                          ? Colors.red.shade700
                          : Colors.green.shade700,
                      icon: isOffline ? Icons.wifi_off : Icons.wifi,
                      message: isOffline
                          ? AppStrings.youAreOffline
                          : AppStrings.backOnline,
                    )
                  : const SizedBox(width: double.infinity),
            ),
            Expanded(
              child: MediaQuery.removePadding(
                context: context,
                removeTop: showBanner,
                child: child,
              ),
            ),
          ],
        );
      },
    );
  }
}

class _Bar extends StatelessWidget {
  const _Bar({required this.color, required this.icon, required this.message});

  final Color color;
  final IconData icon;
  final String message;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: color,
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 16),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: Colors.white, size: 16),
              const SizedBox(width: 8),
              Text(message, style: const TextStyle(color: Colors.white)),
            ],
          ),
        ),
      ),
    );
  }
}
