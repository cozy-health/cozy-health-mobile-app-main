import 'package:flutter/material.dart';
import '../services/device_integrity_service.dart';
import 'app_button.dart';
import 'wellness_panel.dart';

class DeviceIntegrityNotice extends StatefulWidget {
  const DeviceIntegrityNotice({super.key, required this.child, this.service});
  final Widget child;
  final DeviceIntegrityService? service;
  @override
  State<DeviceIntegrityNotice> createState() => _DeviceIntegrityNoticeState();
}

class _DeviceIntegrityNoticeState extends State<DeviceIntegrityNotice> {
  late final _service = widget.service ?? DeviceIntegrityService.instance;
  bool _dismissed = false;
  @override
  void initState() {
    super.initState();
    _service.check();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _service,
    builder: (context, _) => Stack(
      children: [
        widget.child,
        if (_service.warning && !_dismissed)
          Align(
            alignment: Alignment.topCenter,
            child: SafeArea(
              minimum: const EdgeInsets.all(20),
              child: Material(
                type: MaterialType.transparency,
                child: WellnessPanel(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(
                            Icons.shield_outlined,
                            color: wellnessAccentInk(context),
                          ),
                          const SizedBox(width: 16),
                          const Expanded(
                            child: Text(
                              'This device may be rooted or jailbroken. Your information may be less protected. You can continue.',
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      AppButton(
                        text: 'Dismiss',
                        role: AppButtonRole.secondary,
                        onPressed: () => setState(() => _dismissed = true),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
      ],
    ),
  );
}
