import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

class BarcodeScannerDialog extends StatefulWidget {
  const BarcodeScannerDialog({super.key});

  @override
  State<BarcodeScannerDialog> createState() => _BarcodeScannerDialogState();
}

class _BarcodeScannerDialogState extends State<BarcodeScannerDialog> {
  final MobileScannerController controller = MobileScannerController(
    detectionSpeed: DetectionSpeed.unrestricted,
    facing: CameraFacing.front, // Reverting to front for laptops
  );
  final TextEditingController _manualController = TextEditingController();

  @override
  void dispose() {
    controller.dispose();
    _manualController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      clipBehavior: Clip.antiAlias,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 500, maxHeight: 600),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            AppBar(
              title: const Text('Scan Product Barcode'),
              leading: const CloseButton(),
              actions: [
                ValueListenableBuilder(
                  valueListenable: controller,
                  builder: (context, state, child) {
                    final torchState = state.torchState;
                    return IconButton(
                      icon: Icon(
                        torchState == TorchState.on ? Icons.flash_on : Icons.flash_off,
                        color: torchState == TorchState.on ? Colors.yellow : Colors.grey,
                      ),
                      onPressed: () => controller.toggleTorch(),
                    );
                  },
                ),
                IconButton(
                  icon: const Icon(Icons.cameraswitch),
                  onPressed: () => controller.switchCamera(),
                ),
              ],
              elevation: 0,
              backgroundColor: Colors.transparent,
              foregroundColor: Colors.black,
            ),
            Expanded(
              child: Stack(
                children: <Widget>[
                  MobileScanner(
                    controller: controller,
                    fit: BoxFit.cover,
                    onDetect: (capture) {
                      final List<Barcode> barcodes = capture.barcodes;
                      if (barcodes.isNotEmpty) {
                        final String code = barcodes.first.rawValue ?? "";
                        if (code.isNotEmpty) {
                          // Provide immediate visual feedback
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text('Scanned: $code'),
                              duration: const Duration(milliseconds: 500),
                            ),
                          );
                          Navigator.pop(context, code);
                        }
                      }
                    },
                  ),
                  // Scanner Overlay
                  Center(
                    child: Container(
                      width: 250,
                      height: 250,
                      decoration: BoxDecoration(
                        border: Border.all(color: Colors.green, width: 3),
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                  const Positioned(
                    bottom: 24,
                    left: 24,
                    right: 24,
                    child: Card(
                      color: Colors.black54,
                      child: Padding(
                        padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                        child: Text(
                          'Hold the barcode steady inside the green box. Ensure there is good lighting.',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: Colors.white, fontSize: 14),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
              child: Column(
                children: [
                  const Text('Can\'t scan? Enter barcode manually:'),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _manualController,
                          decoration: const InputDecoration(
                            hintText: 'Barcode number',
                            border: OutlineInputBorder(),
                            isDense: true,
                          ),
                          onSubmitted: (value) => Navigator.pop(context, value),
                        ),
                      ),
                      const SizedBox(width: 8),
                      ElevatedButton(
                        onPressed: () => Navigator.pop(context, _manualController.text),
                        child: const Text('Add'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Cancel'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
