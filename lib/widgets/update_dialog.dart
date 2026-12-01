import 'package:flutter/material.dart';
import '../services/update_service.dart';

/// Arabic (RTL) update prompt with download progress. Returns after the system installer is launched.
Future<void> showUpdateDialog(BuildContext context, UpdateInfo info) {
  return showDialog<void>(context: context, barrierDismissible: false, builder: (_) => _UpdateDialog(info));
}

class _UpdateDialog extends StatefulWidget {
  final UpdateInfo info;
  const _UpdateDialog(this.info);
  @override
  State<_UpdateDialog> createState() => _UpdateDialogState();
}

class _UpdateDialogState extends State<_UpdateDialog> {
  double? progress;
  String? error;
  bool needPermission = false;
  bool busy = false;

  Future<void> _go() async {
    setState(() { busy = true; error = null; needPermission = false; progress = 0; });
    try {
      if (!await UpdateService.canInstall()) {
        setState(() { needPermission = true; busy = false; progress = null; });
        await UpdateService.openInstallSettings();
        return;
      }
      final f = await UpdateService.download(widget.info, (p) { if (mounted) setState(() => progress = p); });
      await UpdateService.install(f);
      if (mounted) Navigator.of(context).pop();
    } catch (e) {
      if (mounted) setState(() { error = e.toString(); busy = false; progress = null; });
    }
  }

  @override
  Widget build(BuildContext context) {
    final i = widget.info;
    return Directionality(
      textDirection: TextDirection.rtl,
      child: AlertDialog(
        title: const Text('تحديث جديد متاح'),
        content: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('الإصدار ${i.name}', style: const TextStyle(fontWeight: FontWeight.w700)),
            if (i.changelog.isNotEmpty) ...[const SizedBox(height: 8), Text(i.changelog)],
            if (progress != null) ...[
              const SizedBox(height: 16),
              LinearProgressIndicator(value: progress),
              const SizedBox(height: 6),
              Text('جارٍ التحميل ${((progress ?? 0) * 100).round()}%', style: const TextStyle(fontSize: 12)),
            ],
            if (needPermission) ...[
              const SizedBox(height: 12),
              const Text('لتثبيت التحديث، فعّل خيار «السماح من هذا المصدر» لتطبيق صدقة في الشاشة التي فُتحت، ثم ارجع واضغط تحديث مرة أخرى.',
                  style: TextStyle(fontSize: 13)),
            ],
            if (error != null) ...[
              const SizedBox(height: 12),
              Text('تعذر التحديث: $error', style: const TextStyle(color: Colors.redAccent, fontSize: 12)),
            ],
            const SizedBox(height: 8),
            const Text('سيظهر لك تأكيد واحد من أندرويد، اضغط «تثبيت». بياناتك تبقى كما هي.', style: TextStyle(fontSize: 11)),
          ]),
        ),
        actions: [
          TextButton(onPressed: busy && progress != null ? null : () => Navigator.of(context).pop(), child: const Text('لاحقاً')),
          FilledButton(onPressed: busy ? null : _go, child: Text(error != null || needPermission ? 'إعادة المحاولة' : 'تحديث')),
        ],
      ),
    );
  }
}
