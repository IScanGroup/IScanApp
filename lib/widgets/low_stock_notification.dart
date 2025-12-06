import 'package:flutter/material.dart';
import '../models/product.dart';

class LowStockNotification extends StatelessWidget {
  final Product product;
  final int threshold;
  final bool showAsCard;
  final VoidCallback? onDismiss;

  const LowStockNotification({
    super.key,
    required this.product,
    this.threshold = 20,
    this.showAsCard = true,
    this.onDismiss,
  });

  bool get isLowStock => product.stockQuantity <= threshold;
  bool get isCriticallyLow => product.stockQuantity <= 5;
  bool get isOutOfStock => product.stockQuantity == 0;

  @override
  Widget build(BuildContext context) {
    if (!isLowStock) return const SizedBox.shrink();

    final MaterialColor warningColor = isOutOfStock
        ? Colors.red
        : isCriticallyLow
        ? Colors.orange
        : Colors.amber;

    final IconData warningIcon = isOutOfStock
        ? Icons.error
        : isCriticallyLow
        ? Icons.warning
        : Icons.info;

    final String message = isOutOfStock
        ? 'Out of stock!'
        : isCriticallyLow
        ? 'Critically low stock: ${product.stockQuantity} left'
        : 'Low stock warning: ${product.stockQuantity} left';

    if (!showAsCard) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: warningColor.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: warningColor.withValues(alpha: 0.3)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(warningIcon, size: 16, color: warningColor[700]),
            const SizedBox(width: 4),
            Text(
              '${product.stockQuantity} left',
              style: TextStyle(
                color: warningColor[700],
                fontWeight: FontWeight.w600,
                fontSize: 12,
              ),
            ),
          ],
        ),
      );
    }

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: Card(
        elevation: 4,
        color: warningColor[50],
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(color: warningColor[200]!),
        ),
        child: Container(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              CircleAvatar(
                backgroundColor: warningColor[100],
                child: Icon(warningIcon, color: warningColor[700], size: 24),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      message,
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: warningColor[800],
                        fontSize: 16,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      product.name,
                      style: TextStyle(
                        color: warningColor[700],
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    Text(
                      'Barcode: ${product.barcode}',
                      style: TextStyle(color: warningColor[600], fontSize: 12),
                    ),
                  ],
                ),
              ),
              if (onDismiss != null)
                IconButton(
                  icon: const Icon(Icons.close),
                  color: warningColor[600],
                  onPressed: onDismiss,
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class LowStockBadge extends StatelessWidget {
  final Product product;
  final int threshold;

  const LowStockBadge({super.key, required this.product, this.threshold = 20});

  @override
  Widget build(BuildContext context) {
    if (product.stockQuantity > threshold) return const SizedBox.shrink();

    final bool isCritical = product.stockQuantity <= 5;
    final bool isOutOfStock = product.stockQuantity == 0;

    final MaterialColor badgeColor = isOutOfStock
        ? Colors.red
        : isCritical
        ? Colors.orange
        : Colors.amber;

    final String badgeText = isOutOfStock
        ? 'OUT'
        : isCritical
        ? 'LOW'
        : 'LOW';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: badgeColor[100],
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: badgeColor[300]!, width: 1),
      ),
      child: Text(
        badgeText,
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.bold,
          color: badgeColor[700],
        ),
      ),
    );
  }
}
