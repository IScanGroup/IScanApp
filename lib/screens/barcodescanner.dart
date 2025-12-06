import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:toastification/toastification.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:IScan/models/product.dart';
import 'package:IScan/models/sale.dart';
import 'package:IScan/models/sale_item.dart';
import 'package:IScan/services/barcode_scanner_list_service.dart';

class BarcodeScannerPage extends StatefulWidget {
  const BarcodeScannerPage({super.key});

  @override
  State<BarcodeScannerPage> createState() => _BarcodeScannerPageState();
}

class _BarcodeScannerPageState extends State<BarcodeScannerPage>
    with SingleTickerProviderStateMixin {
  final AudioPlayer _audioPlayer = AudioPlayer();

  Future<void> _playSound(String assetFile) async {
    await _audioPlayer.play(AssetSource(assetFile));
  }

  late final MobileScannerController cameraController;
  bool _isDialogVisible = false;
  bool _isProcessing = false;

  final BarcodeScannerService _scannerService = BarcodeScannerService();
  Sale? _currentSale;
  final List<SaleItem> _saleItems = [];
  String? _lastScannedCode;
  DateTime? _lastScanTime;

  late AnimationController _animationController;
  late Animation<double> _animation;

  @override
  void initState() {
    super.initState();
    _initializeSale();

    _scannerService.debugDatabase();

    cameraController = MobileScannerController(
      facing: CameraFacing.back,
      torchEnabled: false,
      detectionSpeed: DetectionSpeed.normal,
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

  Future<void> _initializeSale() async {
    setState(() => _isProcessing = true);
    try {
      _currentSale = await _scannerService.initializeSale();
      if (_currentSale != null) {
        _saleItems.clear();
        _saleItems.addAll(_currentSale!.items);
      }
    } catch (e) {
      _showErrorToast('Error initializing sale: $e');
    } finally {
      setState(() => _isProcessing = false);
    }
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
        title: const Text(
          'IScan Barcode Scanner',
          style: TextStyle(color: Colors.white),
        ),
        backgroundColor: const Color(0xFF188654),
        actions: [
          IconButton(
            icon: const Icon(Icons.flash_on),
            onPressed: () => cameraController.toggleTorch(),
          ),
          // Add debug button
          IconButton(
            icon: const Icon(Icons.bug_report),
            onPressed: _debugSales,
            tooltip: 'Debug Sales',
          ),
          if (_saleItems.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.check_circle),
              onPressed: _confirmSale,
              tooltip: 'Confirm Sale',
            ),
        ],
      ),
      body: Stack(
        alignment: Alignment.center,
        children: [
          MobileScanner(
            controller: cameraController,
            fit: BoxFit.cover,
            scanWindow: Rect.fromCenter(
              center: Offset(size.width / 2, frameTopOffset + frameHeight / 2),
              width: frameWidth,
              height: frameHeight,
            ),
            onDetect: (capture) async {
              if (_isDialogVisible || _isProcessing) return;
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

              await _handleScannedBarcode(code);

              setState(() => _isDialogVisible = false);
              cameraController.start();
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
                                  Colors.greenAccent.withAlpha(50),
                                  Colors.greenAccent,
                                  Colors.greenAccent.withAlpha(50),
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
          if (_isProcessing)
            Container(
              color: Colors.black54,
              child: const Center(child: CircularProgressIndicator()),
            ),
        ],
      ),
    );
  }

  // Add this method
  Future<void> _debugSales() async {
    print('🔍 Manual sales debug triggered');
    await _scannerService.debugAllSales();

    // Show a dialog with the info
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Sales Debug'),
        content: const Text('Check console for sales debug information'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  Future<void> _handleScannedBarcode(String barcode) async {
    setState(() => _isProcessing = true);

    try {
      final product = await _scannerService.getProductByBarcode(barcode);

      if (product == null) {
        await _playSound('audio/error-08-206492.mp3');
        _showErrorToast('Product not found for barcode: $barcode');
        return;
      }

      if (product.stockQuantity <= 0) {
        _showErrorToast('Product out of stock: ${product.name}');
        return;
      }

      final existingItemIndex = _saleItems.indexWhere(
        (item) => item.product.barcode == barcode,
      );

      int currentQuantity = 0;
      if (existingItemIndex != -1) {
        currentQuantity = _saleItems[existingItemIndex].quantity;
      }

      final quantity = await _showQuantityDialog(
        context,
        product,
        currentQuantity,
      );

      if (quantity != null && quantity > 0) {
        await _addOrUpdateSaleItem(product, quantity, existingItemIndex);

        // Check for low stock after adding item and show alert
        final remainingStock = product.stockQuantity - quantity;
        if (remainingStock <= 20 && remainingStock > 0) {
          _showLowStockAlert(product, remainingStock);
        }
      }
    } catch (e) {
      _showErrorToast('Error scanning product: $e');
    } finally {
      setState(() => _isProcessing = false);
    }
  }

  Future<void> _addOrUpdateSaleItem(
    Product product,
    int quantity,
    int existingItemIndex,
  ) async {
    if (_currentSale == null) {
      await _initializeSale();
    }

    try {
      if (existingItemIndex != -1) {
        final updatedItem = await _scannerService.updateSaleItemQuantity(
          saleItem: _saleItems[existingItemIndex],
          newQuantity: quantity,
        );
        setState(() {
          _saleItems[existingItemIndex] = updatedItem;
        });
      } else {
        final newItem = await _scannerService.addSaleItem(
          saleId: _currentSale!.id!,
          product: product,
          quantity: quantity,
        );
        setState(() {
          _saleItems.add(newItem);
        });
      }

      await _playSound(
        'audio/confirmation-upward sound effect __ confirmation button.mp3',
      );
      _showSuccessToast('Added ${product.name} x$quantity');
    } catch (e) {
      _showErrorToast('Error adding item: $e');
    }
  }

  Future<int?> _showQuantityDialog(
    BuildContext context,
    Product product,
    int currentQuantity,
  ) async {
    final TextEditingController quantityController = TextEditingController(
      text: currentQuantity > 0 ? currentQuantity.toString() : '1',
    );

    // Play beep sound right before showing the dialog
    await _playSound('audio/Barcode scanner beep sound (sound effect) 4.mp3');

    return showDialog<int>(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return Dialog(
              backgroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 25,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            Colors.green.shade400,
                            Colors.green.shade700,
                          ],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(15),
                      ),
                      padding: const EdgeInsets.symmetric(
                        vertical: 12,
                        horizontal: 16,
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(
                            Icons.qr_code,
                            color: Colors.white,
                            size: 22,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              product.name,
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w600,
                                fontSize: 18,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 18),
                    Text(
                      'Barcode: ${product.barcode}',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Colors.grey.shade800,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Price: ₱${product.price.toStringAsFixed(2)}',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Colors.green.shade700,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Stock Available: ${product.stockQuantity}',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: product.stockQuantity > 5
                            ? Colors.green.shade700
                            : Colors.orange.shade700,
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
                        prefixIcon: Icon(
                          Icons.shopping_basket,
                          color: Colors.green.shade600,
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderSide: BorderSide(
                            color: Colors.green.shade600,
                            width: 2,
                          ),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderSide: BorderSide(
                            color: Colors.green.shade300,
                            width: 1.5,
                          ),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        errorText: _validateQuantity(
                          quantityController.text,
                          product.stockQuantity,
                          currentQuantity,
                        ),
                      ),
                      onChanged: (value) {
                        setDialogState(() {});
                      },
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
                            backgroundColor: Colors.green.shade600,
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 18,
                              vertical: 10,
                            ),
                          ),
                          onPressed:
                              _validateQuantity(
                                    quantityController.text,
                                    product.stockQuantity,
                                    currentQuantity,
                                  ) ==
                                  null
                              ? () {
                                  final text = quantityController.text.trim();
                                  if (text.isNotEmpty) {
                                    Navigator.pop(context, int.parse(text));
                                  }
                                }
                              : null,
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
      },
    );
  }

  String? _validateQuantity(
    String input,
    int stockQuantity,
    int currentQuantity,
  ) {
    if (input.isEmpty) return 'Please enter quantity';
    final quantity = int.tryParse(input);
    if (quantity == null) return 'Please enter a valid number';
    if (quantity <= 0) return 'Quantity must be greater than 0';

    final totalRequested =
        quantity + (currentQuantity > 0 ? 0 : currentQuantity);
    if (totalRequested > stockQuantity) {
      return 'Only $stockQuantity available in stock';
    }
    return null;
  }

  Widget _transactionSummaryCard(ScrollController scrollController) {
    final totalAmount = _saleItems.fold(
      0.0,
      (sum, item) => sum + item.subtotal,
    );

    return Container(
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.95),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
        boxShadow: const [
          BoxShadow(
            color: Colors.black26,
            blurRadius: 8,
            offset: Offset(0, -2),
          ),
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
                  '${_saleItems.length} items',
                  style: const TextStyle(fontWeight: FontWeight.w500),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 15),
            child: Row(
              children: [
                Text(
                  'Total: ₱${totalAmount.toStringAsFixed(2)}',
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                    color: Colors.green,
                  ),
                ),
                const Spacer(),
                if (_saleItems.isNotEmpty)
                  ElevatedButton.icon(
                    onPressed: () async {
                      await _confirmSale();
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.green.shade600,
                      foregroundColor: Colors.white,
                    ),
                    icon: const Icon(Icons.check_circle, size: 18),
                    label: const Text('Confirm Sale'),
                  ),
              ],
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: _saleItems.isEmpty
                ? const Center(
                    child: Text(
                      'No items scanned yet',
                      style: TextStyle(color: Colors.grey),
                    ),
                  )
                : ListView.builder(
                    controller: scrollController,
                    itemCount: _saleItems.length,
                    itemBuilder: (context, index) {
                      final item = _saleItems[index];
                      return _buildSaleItemCard(item, index);
                    },
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildSaleItemCard(SaleItem item, int index) {
    final remainingStock = item.product.stockQuantity - item.quantity;

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        leading: CircleAvatar(
          backgroundColor: Colors.green.shade100,
          child: Text(
            item.product.name[0].toUpperCase(),
            style: TextStyle(
              color: Colors.green.shade800,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        title: Text(
          item.product.name,
          style: const TextStyle(fontWeight: FontWeight.w500),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Barcode: ${item.product.barcode}'),
            Text(
              '₱${item.unitPrice.toStringAsFixed(2)} × ${item.quantity} = ₱${item.subtotal.toStringAsFixed(2)}',
              style: TextStyle(
                color: Colors.green.shade700,
                fontWeight: FontWeight.w600,
              ),
            ),
            Text(
              'Remaining Stock: $remainingStock',
              style: TextStyle(
                color: remainingStock <= 2
                    ? Colors.orange.shade700
                    : Colors.grey.shade600,
                fontSize: 12,
              ),
            ),
          ],
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              icon: const Icon(Icons.remove, size: 18),
              onPressed: item.quantity > 1
                  ? () => _updateItemQuantity(item, item.quantity - 1)
                  : null,
              style: IconButton.styleFrom(
                backgroundColor: Colors.grey.shade200,
                padding: const EdgeInsets.all(4),
              ),
            ),

            SizedBox(
              width: 40,
              child: TextField(
                textAlign: TextAlign.center,
                controller: TextEditingController(
                  text: item.quantity.toString(),
                ),
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  border: InputBorder.none,
                  contentPadding: EdgeInsets.zero,
                ),
                onSubmitted: (value) {
                  final newQuantity = int.tryParse(value);
                  if (newQuantity != null &&
                      newQuantity > 0 &&
                      newQuantity <= item.product.stockQuantity) {
                    _updateItemQuantity(item, newQuantity);
                  }
                },
              ),
            ),

            IconButton(
              icon: const Icon(Icons.add, size: 18),
              onPressed: item.quantity < item.product.stockQuantity
                  ? () => _updateItemQuantity(item, item.quantity + 1)
                  : null,
              style: IconButton.styleFrom(
                backgroundColor: Colors.grey.shade200,
                padding: const EdgeInsets.all(4),
              ),
            ),

            IconButton(
              icon: const Icon(Icons.delete, size: 18, color: Colors.red),
              onPressed: () => _deleteItem(item),
              style: IconButton.styleFrom(
                backgroundColor: Colors.red.shade50,
                padding: const EdgeInsets.all(4),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _updateItemQuantity(SaleItem item, int newQuantity) async {
    if (newQuantity > item.product.stockQuantity) {
      _showErrorToast(
        'Cannot exceed available stock: ${item.product.stockQuantity}',
      );
      return;
    }

    if (newQuantity <= 0) {
      await _deleteItem(item);
      return;
    }

    setState(() => _isProcessing = true);
    try {
      final updatedItem = await _scannerService.updateSaleItemQuantity(
        saleItem: item,
        newQuantity: newQuantity,
      );

      setState(() {
        final index = _saleItems.indexWhere((i) => i.id == item.id);
        if (index != -1) {
          _saleItems[index] = updatedItem;
        }
      });
    } catch (e) {
      _showErrorToast('Error updating quantity: $e');
    } finally {
      setState(() => _isProcessing = false);
    }
  }

  Future<void> _deleteItem(SaleItem item) async {
    setState(() => _isProcessing = true);
    try {
      final success = await _scannerService.deleteSaleItem(item);
      if (success) {
        setState(() {
          _saleItems.removeWhere((i) => i.id == item.id);
        });
        _showSuccessToast('Item removed from sale');
      }
    } catch (e) {
      _showErrorToast('Error deleting item: $e');
    } finally {
      setState(() => _isProcessing = false);
    }
  }

  Future<void> _confirmSale() async {
    if (_saleItems.isEmpty) {
      _showErrorToast('No items to confirm');
      return;
    }

    // Show confirmation modal first
    final shouldProceed = await _showConfirmationModal();
    if (!shouldProceed) {
      return;
    }

    setState(() => _isProcessing = true);
    try {
      final sale = Sale(
        id: _currentSale!.id,
        isCompleted: true,
        createdAt: _currentSale!.createdAt,
        items: _saleItems,
      );

      print('🚀 Starting sale confirmation process...');
      final success = await _scannerService.confirmSale(sale);

      if (success) {
        await _playSound(
          'audio/confirmation-upward sound effect __ confirmation button.mp3',
        );
        _showSuccessToast('Sale confirmed successfully!');

        // Debug: Check all sales after confirmation
        await _scannerService.debugAllSales();

        setState(() {
          _saleItems.clear();
          _currentSale = null;
        });
        await _initializeSale();
      } else {
        _showErrorToast('Failed to confirm sale');
      }
    } catch (e) {
      print('❌ Error in _confirmSale: $e');
      _showErrorToast('Error confirming sale: $e');
    } finally {
      setState(() => _isProcessing = false);
    }
  }

  Future<bool> _showConfirmationModal() async {
    final totalAmount = _saleItems.fold(
      0.0,
      (sum, item) => sum + item.subtotal,
    );

    return await showDialog<bool>(
          context: context,
          barrierDismissible: false,
          builder: (BuildContext context) {
            return Dialog(
              backgroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
              child: Container(
                padding: const EdgeInsets.all(20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Header
                    Container(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            Colors.green.shade400,
                            Colors.green.shade700,
                          ],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(15),
                      ),
                      padding: const EdgeInsets.symmetric(
                        vertical: 12,
                        horizontal: 16,
                      ),
                      child: const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.shopping_cart_checkout,
                            color: Colors.white,
                            size: 24,
                          ),
                          SizedBox(width: 8),
                          Text(
                            "Confirm Sale",
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w600,
                              fontSize: 20,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),

                    // Order Summary
                    const Text(
                      'Order Summary',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 18,
                      ),
                    ),
                    const SizedBox(height: 10),

                    // Items List
                    Container(
                      constraints: const BoxConstraints(maxHeight: 200),
                      child: ListView.builder(
                        shrinkWrap: true,
                        itemCount: _saleItems.length,
                        itemBuilder: (context, index) {
                          final item = _saleItems[index];
                          return Container(
                            margin: const EdgeInsets.symmetric(vertical: 4),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 8,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.grey.shade50,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        item.product.name,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                      Text(
                                        '${item.quantity} × ₱${item.unitPrice.toStringAsFixed(2)}',
                                        style: TextStyle(
                                          color: Colors.grey.shade600,
                                          fontSize: 12,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Text(
                                  '₱${item.subtotal.toStringAsFixed(2)}',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w600,
                                    color: Colors.green,
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                    ),

                    const SizedBox(height: 15),
                    const Divider(),

                    // Total Amount
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Total Amount:',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),
                          Text(
                            '₱${totalAmount.toStringAsFixed(2)}',
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 18,
                              color: Colors.green,
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 20),

                    // Warning Message
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.orange.shade50,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: Colors.orange.shade200),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.warning_amber,
                            color: Colors.orange.shade700,
                            size: 20,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'This action cannot be undone. Please review your order before confirming.',
                              style: TextStyle(
                                color: Colors.orange.shade800,
                                fontSize: 12,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 20),

                    // Buttons
                    Row(
                      children: [
                        Expanded(
                          child: TextButton(
                            onPressed: () => Navigator.of(context).pop(false),
                            style: TextButton.styleFrom(
                              backgroundColor: Colors.grey.shade200,
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                            ),
                            child: Text(
                              'Cancel',
                              style: TextStyle(
                                color: Colors.grey.shade700,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: ElevatedButton(
                            onPressed: () => Navigator.of(context).pop(true),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.green.shade600,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                            ),
                            child: const Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(Icons.check_circle, size: 18),
                                SizedBox(width: 6),
                                Text(
                                  'Confirm Sale',
                                  style: TextStyle(fontWeight: FontWeight.w600),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        ) ??
        false; // Return false if dialog is dismissed
  }

  void _showSuccessToast(String message) {
    toastification.show(
      context: context,
      type: ToastificationType.success,
      style: ToastificationStyle.flat, // Simple flat style
      title: Text(message),
      alignment: Alignment.topCenter,
      autoCloseDuration: const Duration(seconds: 3),
      borderRadius: BorderRadius.circular(12),
      showProgressBar: true,
      margin: const EdgeInsets.only(top: 16, left: 16, right: 16),
    );
  }

  void _showErrorToast(String message) {
    _playSound('audio/error-08-206492.mp3');
    toastification.show(
      context: context,
      type: ToastificationType.error,
      style: ToastificationStyle.fillColored,
      title: Text(message),
      alignment: Alignment.topCenter,
      autoCloseDuration: const Duration(seconds: 4),
      borderRadius: BorderRadius.circular(12),
      showProgressBar: true,
      margin: const EdgeInsets.only(top: 16, left: 16, right: 16),
    );
  }

  void _showLowStockAlert(Product product, int remainingStock) {
    final isVeryLow = remainingStock <= 5;

    toastification.show(
      context: context,
      type: ToastificationType.warning,
      style: ToastificationStyle.fillColored,
      title: Text(isVeryLow ? 'Very Low Stock!' : 'Low Stock Warning'),
      description: Text(
        '${product.name} has only $remainingStock units left in stock',
      ),
      alignment: Alignment.topCenter,
      autoCloseDuration: const Duration(seconds: 6),
      borderRadius: BorderRadius.circular(12),
      showProgressBar: true,
      margin: const EdgeInsets.only(top: 16, left: 16, right: 16),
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

    final RRect roundedRect = RRect.fromRectAndRadius(
      rect,
      const Radius.circular(20),
    );

    canvas.drawRRect(roundedRect, borderPaint);
  }

  @override
  bool shouldRepaint(CustomPainter oldDelegate) => false;
}
