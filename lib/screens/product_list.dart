import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../models/product.dart';
import '../services/product_service.dart';

class ProductListScreen extends StatefulWidget {
  const ProductListScreen({super.key});

  @override
  State<ProductListScreen> createState() => _ProductListScreenState();
}

class _ProductListScreenState extends State<ProductListScreen> {
  final ProductService _service = ProductService();
  late Future<List<Product>> _productsFuture;

  @override
  void initState() {
    super.initState();
    _loadProducts();
  }

  void _loadProducts() {
    setState(() {
      _productsFuture = _service.getAll();
    });
  }

  Future<void> _showAddProductDialog() async {
    final formKey = GlobalKey<FormState>();
    String name = '';
    String barcode = '';
    String description = '';
    String priceText = '';
    String qtyText = '0';

    final result = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Add Product'),
        content: Form(
          key: formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  decoration: const InputDecoration(labelText: 'Name'),
                  validator: (v) => (v == null || v.trim().isEmpty) ? 'Required' : null,
                  onSaved: (v) => name = v!.trim(),
                ),
                TextFormField(
                  decoration: const InputDecoration(labelText: 'Barcode (unique)'),
                  validator: (v) => (v == null || v.trim().isEmpty) ? 'Required' : null,
                  onSaved: (v) => barcode = v!.trim(),
                ),
                TextFormField(
                  decoration: const InputDecoration(labelText: 'Price'),
                  keyboardType: TextInputType.numberWithOptions(decimal: true),
                  validator: (v) {
                    if (v == null || v.trim().isEmpty) return 'Required';
                    final parsed = double.tryParse(v);
                    if (parsed == null) return 'Invalid number';
                    return null;
                  },
                  onSaved: (v) => priceText = v!.trim(),
                ),
                TextFormField(
                  decoration: const InputDecoration(labelText: 'Initial quantity'),
                  keyboardType: TextInputType.number,
                  initialValue: '0',
                  validator: (v) {
                    if (v == null || v.trim().isEmpty) return 'Required';
                    if (int.tryParse(v) == null) return 'Invalid integer';
                    return null;
                  },
                  onSaved: (v) => qtyText = v!.trim(),
                ),
                TextFormField(
                  decoration: const InputDecoration(labelText: 'Description (optional)'),
                  onSaved: (v) => description = v?.trim() ?? '',
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              if (formKey.currentState?.validate() ?? false) {
                formKey.currentState?.save();
                final price = double.parse(priceText);
                final qty = int.parse(qtyText);
                final product = Product(
                  name: name,
                  barcode: barcode,
                  description: description.isEmpty ? null : description,
                  price: price,
                  stockQuantity: qty,
                  productImage: null,
                );

                final navigator = Navigator.of(context);
                final messenger = ScaffoldMessenger.of(context);

                try {
                  await _service.create(product);
                  if (mounted) {
                    navigator.pop(true);
                    _loadProducts();
                    messenger.showSnackBar(const SnackBar(content: Text('Product created')));
                  }
                } catch (e) {
                  if (kDebugMode) print('Create product error: $e');
                  messenger.showSnackBar(const SnackBar(content: Text('Failed to create product')));
                }
              }
            },
            child: const Text('Add'),
          ),
        ],
      ),
    );

    if (result == true) {
      _loadProducts();
    }
  }

  Future<void> _adjustQuantityDialog(Product p, {bool setAbsolute = false}) async {
    final formKey = GlobalKey<FormState>();
    String qtyText = '';

    final result = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(setAbsolute ? 'Set Quantity' : 'Adjust Quantity'),
        content: Form(
          key: formKey,
          child: TextFormField(
            decoration: InputDecoration(
              labelText: setAbsolute ? 'New quantity for ${p.name}' : 'Amount to add (use negative to subtract)',
            ),
            keyboardType: TextInputType.number,
            validator: (v) => (v == null || v.trim().isEmpty)
                ? 'Required'
                : (int.tryParse(v) == null ? 'Invalid' : null),
            onSaved: (v) => qtyText = v!.trim(),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(false), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              if (formKey.currentState?.validate() ?? false) {
                formKey.currentState?.save();
                final val = int.parse(qtyText);

                final messenger = ScaffoldMessenger.of(context);
                final navigator = Navigator.of(context);

                try {
                  final newQty = setAbsolute ? val : (p.stockQuantity + val);
                  await _service.updateStock(p.id!, newQty);
                  if (mounted) {
                    navigator.pop(true);
                    _loadProducts();
                    messenger.showSnackBar(const SnackBar(content: Text('Quantity updated')));
                  }
                } catch (e) {
                  if (kDebugMode) print('Update stock error: $e');
                  messenger.showSnackBar(const SnackBar(content: Text('Failed to update quantity')));
                }
              }
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );

    if (result == true) _loadProducts();
  }

  Widget _buildTile(Product p) {
    final image = p.productImage;
    Widget leading;

    if (image != null) {
      leading = CircleAvatar(backgroundImage: MemoryImage(image));
    } else if (p.icon != null) {
      leading = CircleAvatar(child: Icon(p.icon));
    } else {
      leading = const CircleAvatar(child: Icon(Icons.inventory_2));
    }

    return ListTile(
      leading: leading,
      title: Text(p.name),
      subtitle: Text(
        'Barcode: ${p.barcode}\nQty: ${p.stockQuantity} • Price: ${p.price.toStringAsFixed(2)}',
      ),
      isThreeLine: true,
      trailing: SizedBox(
        width: 140,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            IconButton(
              icon: const Icon(Icons.remove_circle_outline),
              tooltip: 'Decrease by 1',
              onPressed: () async {
                if (p.id == null) return;
                final newQty = (p.stockQuantity - 1).clamp(0, 1 << 31);
                await _service.updateStock(p.id!, newQty);
                _loadProducts();
              },
            ),
            IconButton(
              icon: const Icon(Icons.add_circle_outline),
              tooltip: 'Increase by 1',
              onPressed: () async {
                if (p.id == null) return;
                final newQty = p.stockQuantity + 1;
                await _service.updateStock(p.id!, newQty);
                _loadProducts();
              },
            ),
            PopupMenuButton<int>(
              onSelected: (v) {
                if (v == 1) _adjustQuantityDialog(p, setAbsolute: false);
                if (v == 2) _adjustQuantityDialog(p, setAbsolute: true);
              },
              itemBuilder: (context) => const [
                PopupMenuItem(value: 1, child: Text('Manual adjust')),
                PopupMenuItem(value: 2, child: Text('Set absolute')),
              ],
            ),
          ],
        ),
      ),
      onTap: () => _showProductDetails(p),
    );
  }

  void _showProductDetails(Product p) {
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(p.name),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Barcode: ${p.barcode}'),
            const SizedBox(height: 8),
            Text('Quantity: ${p.stockQuantity}'),
            const SizedBox(height: 8),
            Text('Price: ${p.price.toStringAsFixed(2)}'),
            const SizedBox(height: 8),
            if (p.description != null) Text('Description: ${p.description}'),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Close')),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // REMOVED APPBAR — replaced with green header

      body: Column(
        children: [
          // GREEN HEADER
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 16),
            color: Colors.green,
            child: const Text(
              "Inventory",
              style: TextStyle(
                color: Colors.white,
                fontSize: 22,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),

          // BODY
          Expanded(
            child: FutureBuilder<List<Product>>(
              future: _productsFuture,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (snapshot.hasError) {
                  return Center(child: Text('Error: ${snapshot.error}'));
                }

                final products = snapshot.data ?? [];
                if (products.isEmpty) {
                  return const Center(
                    child: Text('No products yet. Use the + button to add.'),
                  );
                }

                return RefreshIndicator(
                  onRefresh: () async => _loadProducts(),
                  child: ListView.separated(
                    physics: const AlwaysScrollableScrollPhysics(),
                    itemCount: products.length,
                    separatorBuilder: (context, i) => const Divider(height: 1),
                    itemBuilder: (context, i) => _buildTile(products[i]),
                  ),
                );
              },
            ),
          ),
        ],
      ),

      floatingActionButton: FloatingActionButton(
        onPressed: _showAddProductDialog,
        tooltip: 'Add product',
        backgroundColor: Colors.green,
        child: const Icon(Icons.add),
      ),
    );
  }
}
