import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:toastification/toastification.dart';

class BarcodeScannerPage extends StatefulWidget {
  const BarcodeScannerPage({super.key});

  @override
  State<BarcodeScannerPage> createState() => _BarcodeScannerPageState();
}

class _BarcodeScannerPageState extends State<BarcodeScannerPage>
    with SingleTickerProviderStateMixin {
  late final MobileScannerController cameraController;
  bool _isDialogVisible = false;

  final List<Map<String, dynamic>> _scannedItems = [];
  String? _lastScannedCode;
  DateTime? _lastScanTime;

  late AnimationController _animationController;
  late Animation<double> _animation;

  @override
  void initState() {
    super.initState();

    cameraController = MobileScannerController(
      facing: CameraFacing.back, 
      torchEnabled: false,
      detectionSpeed:
          DetectionSpeed.normal, 
      autoStart: true,
      returnImage: false, 
      formats: [BarcodeFormat.all],
      detectionTimeoutMs: 500, 
    );

    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat(reverse: true);

    _animation = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    cameraController.dispose();
    _animationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final frameWidth = size.width * 0.8;
    final frameHeight = size.height * 0.23;
    final frameTopOffset = size.height * 0.15;

    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        title: const Text('Iscan Barcode Scanner'),
        backgroundColor: const Color.fromARGB(255, 52, 253, 136),
        actions: [
          IconButton(
            icon: const Icon(Icons.flash_on),
            onPressed: () => cameraController.toggleTorch(),
          ),
        ],
      ),
      body: Stack(
        alignment: Alignment.center,
        children: [
          // Camera preview
          MobileScanner(
            controller: cameraController,
            fit: BoxFit.cover,
            scanWindow: Rect.fromCenter(
              center: Offset(size.width / 2, frameTopOffset + frameHeight / 2),
              width: frameWidth,
              height: frameHeight,
            ),
            onDetect: (capture) async {
              if (_isDialogVisible) return;
              final barcode = capture.barcodes.firstOrNull;
              final code = barcode?.rawValue?.trim();
              if (code == null) return;
              final now = DateTime.now();
              if (_lastScannedCode == code &&
                  _lastScanTime != null &&
                  now.difference(_lastScanTime!).inMilliseconds < 1000) {
                return;
              }

              _lastScannedCode = code;
              _lastScanTime = now;

              setState(() => _isDialogVisible = true);
              cameraController.stop();

              final quantity = await _showQuantityDialog(context, code);

              setState(() => _isDialogVisible = false);
              cameraController.start();

              if (quantity != null && quantity > 0) {
                _addItem(code, quantity);
              }
            },
          ),
          Positioned(
            top: frameTopOffset,
            child: CustomPaint(
              painter: ScannerOverlayPainter(frameWidth, frameHeight),
              child: SizedBox(
                width: frameWidth,
                height: frameHeight,
                child: AnimatedBuilder(
                  animation: _animationController,
                  builder: (context, child) {
                    return Stack(
                      children: [
                        Positioned(
                          top: _animation.value * (frameHeight - 4),
                          left: 0,
                          right: 0,
                          child: Container(
                            height: 4,
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                colors: [
                                  Colors.greenAccent.withValues(alpha: 0.2),
                                  Colors.greenAccent,
                                  Colors.greenAccent.withValues(alpha: 0.2),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ),
            ),
          ),
          DraggableScrollableSheet(
            initialChildSize: 0.25,
            minChildSize: 0.2,
            maxChildSize: 0.8,
            builder: (context, scrollController) {
              return _transactionSummaryCard(scrollController);
            },
          ),
        ],
      ),
    );
  }

  void _addItem(String barcode, int quantity) {
    setState(() {
      final existingIndex =
          _scannedItems.indexWhere((item) => item['barcode'] == barcode);
      if (existingIndex != -1) {
        _scannedItems[existingIndex]['quantity'] += quantity;
      } else {
        _scannedItems.add({'barcode': barcode, 'quantity': quantity});
      }
    });
    
    toastification.show(
      context: context,
      type: ToastificationType.success,
      style: ToastificationStyle.fillColored,
      title: Text('Item Added'),
      description: Text('Added $quantity × [$barcode]'),
      alignment: Alignment.topCenter, 
      autoCloseDuration: const Duration(seconds: 2),
      borderRadius: BorderRadius.circular(12),
      showProgressBar: true,
      margin: const EdgeInsets.only(top: 16, left: 16, right: 16), 
    );
  }

  Future<int?> _showQuantityDialog(BuildContext context, String barcode) async {
    final TextEditingController quantityController = TextEditingController();

    return showDialog<int>(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) {
        return Dialog(
          backgroundColor: Colors.white,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 25),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [Colors.green.shade400, Colors.green.shade700],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(15),
                  ),
                  padding:
                      const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: const [
                      Icon(Icons.qr_code, color: Colors.white, size: 22),
                      SizedBox(width: 8),
                      Text(
                        "Item Detected",
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w600,
                          fontSize: 18,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                Text(
                  'Barcode: $barcode',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Colors.grey.shade800,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 15),
                TextField(
                  controller: quantityController,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    labelText: 'Enter Quantity',
                    labelStyle: TextStyle(color: Colors.green.shade700),
                    prefixIcon: Icon(Icons.shopping_basket,
                        color: Colors.green.shade600),
                    focusedBorder: OutlineInputBorder(
                      borderSide:
                          BorderSide(color: Colors.green.shade600, width: 2),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderSide:
                          BorderSide(color: Colors.green.shade300, width: 1.5),
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    TextButton(
                      onPressed: () => Navigator.pop(context),
                      child: Text(
                        'Cancel',
                        style: TextStyle(color: Colors.grey.shade600),
                      ),
                    ),
                    const SizedBox(width: 8),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Color(0xFF188654),
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 18, vertical: 10),
                      ),
                      onPressed: () {
                        final text = quantityController.text.trim();
                        if (text.isNotEmpty) {
                          Navigator.pop(context, int.parse(text));
                        }
                      },
                      child: const Text('Confirm'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _transactionSummaryCard(ScrollController scrollController) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.95),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
        boxShadow: const [
          BoxShadow(color: Colors.black26, blurRadius: 8, offset: Offset(0, -2)),
        ],
      ),
      child: Column(
        children: [
          Container(
            width: 40,
            height: 5,
            margin: const EdgeInsets.symmetric(vertical: 10),
            decoration: BoxDecoration(
              color: Colors.grey[400],
              borderRadius: BorderRadius.circular(10),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 8),
            child: Row(
              children: [
                const Icon(Icons.shopping_cart, color: Color(0xFF188654)),
                const SizedBox(width: 8),
                const Text(
                  'Current Transaction',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                ),
                const Spacer(),
                Text(
                  '${_scannedItems.length} items',
                  style: const TextStyle(fontWeight: FontWeight.w500),
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: _scannedItems.isEmpty
                ? const Center(child: Text('No items scanned yet'))
                : ListView.builder(
                    controller: scrollController,
                    itemCount: _scannedItems.length,
                    itemBuilder: (context, index) {
                      final item = _scannedItems[index];
                      return ListTile(
                        dense: true,
                        title: Text(item['barcode']),
                        trailing: Text('x${item['quantity']}'),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

class ScannerOverlayPainter extends CustomPainter {
  final double frameWidth;
  final double frameHeight;

  ScannerOverlayPainter(this.frameWidth, this.frameHeight);

  @override
  void paint(Canvas canvas, Size size) {
    final Paint borderPaint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3;

    final Rect rect = Rect.fromLTWH(
      (size.width - frameWidth) / 2,
      (size.height - frameHeight) / 2,
      frameWidth,
      frameHeight,
    );

    final RRect roundedRect =
        RRect.fromRectAndRadius(rect, const Radius.circular(20));

    canvas.drawRRect(roundedRect, borderPaint);
  }

  @override
  bool shouldRepaint(CustomPainter oldDelegate) => false;
}