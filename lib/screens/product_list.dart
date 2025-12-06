import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../models/product.dart';
import '../services/product_service.dart';
import '../widgets/low_stock_notification.dart';

class ProductListScreen extends StatefulWidget {
  const ProductListScreen({super.key});

  @override
  State<ProductListScreen> createState() => _ProductListScreenState();
}

class _ProductListScreenState extends State<ProductListScreen> {
  final ProductService _service = ProductService();
  late List<Product> _products;
  late final ScrollController _scrollController;
  bool _isInitialLoading = true;
  bool _isFetching = false;
  final TextEditingController _searchController = TextEditingController();
  List<Product> _filteredProducts = [];
  bool _isSearching = false;
  final int _lowStockThreshold = 20;

  @override
  void initState() {
    super.initState();
    _scrollController = ScrollController();
    _products = [];
    _filteredProducts = [];
    _loadProducts(initial: true);
    _searchController.addListener(() {
      _filterProducts();
    });
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadProducts({bool initial = false}) async {
    if (initial) {
      setState(() {
        _isInitialLoading = true;
      });
    } else {
      setState(() {
        _isFetching = true;
      });
    }

    try {
      final list = await _service.getAll();
      setState(() {
        _products = list;
        _filteredProducts = list;
      });
    } catch (_) {
    } finally {
      setState(() {
        _isInitialLoading = false;
        _isFetching = false;
      });
    }
  }

  void _filterProducts() {
    final query = _searchController.text.toLowerCase().trim();

    if (query.isEmpty) {
      setState(() {
        _filteredProducts = _products;
        _isSearching = false;
      });
    } else {
      setState(() {
        _isSearching = true;
        _filteredProducts = _products.where((product) {
          return product.name.toLowerCase().contains(query);
        }).toList();
      });
    }
  }

  List<Product> get _lowStockProducts {
    return _products
        .where(
          (product) =>
              product.stockQuantity <= _lowStockThreshold && product.isActive,
        )
        .toList();
  }

  // Clear search method
  void _clearSearch() {
    _searchController.clear();
    setState(() {
      _isSearching = false;
    });
  }

  Future<void> _updateStock(Product p, int delta) async {
    if (p.id == null) return;

    // Prevent negative quantities
    final newQty = p.stockQuantity + delta;
    if (newQty < 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Quantity cannot be negative'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    final messenger = ScaffoldMessenger.of(context);
    try {
      await _service.updateStock(p.id!, newQty);
      _loadProducts();
    } catch (e) {
      if (kDebugMode) print('Update stock error: $e');
      messenger.showSnackBar(
        const SnackBar(content: Text('Failed to update quantity')),
      );
    }
  }

  Future<void> _toggleActive(Product p) async {
    if (p.id == null) return;

    final messenger = ScaffoldMessenger.of(context);
    try {
      final updatedProduct = Product(
        id: p.id,
        name: p.name,
        barcode: p.barcode,
        description: p.description,
        price: p.price,
        stockQuantity: p.stockQuantity,
        productImage: p.productImage,
        isActive: !p.isActive,
        createdAt: p.createdAt,
        icon: p.icon,
      );
      await _service.update(updatedProduct);
      _loadProducts();
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            p.isActive ? 'Product deactivated' : 'Product activated',
          ),
        ),
      );
    } catch (e) {
      if (kDebugMode) print('Toggle active error: $e');
      messenger.showSnackBar(
        const SnackBar(content: Text('Failed to update product')),
      );
    }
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
                  validator: (v) =>
                      (v == null || v.trim().isEmpty) ? 'Required' : null,
                  onSaved: (v) => name = v!.trim(),
                ),
                TextFormField(
                  decoration: const InputDecoration(
                    labelText: 'Barcode (unique)',
                  ),
                  validator: (v) =>
                      (v == null || v.trim().isEmpty) ? 'Required' : null,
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
                  decoration: const InputDecoration(
                    labelText: 'Initial quantity',
                  ),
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
                  decoration: const InputDecoration(
                    labelText: 'Description (optional)',
                  ),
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
                    messenger.showSnackBar(
                      const SnackBar(content: Text('Product created')),
                    );
                  }
                } catch (e) {
                  if (kDebugMode) print('Create product error: $e');
                  messenger.showSnackBar(
                    const SnackBar(content: Text('Failed to create product')),
                  );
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

  Future<void> _adjustQuantityDialog(
    Product p, {
    bool setAbsolute = false,
  }) async {
    if (p.id == null) return;

    final formKey = GlobalKey<FormState>();
    String qtyText = '';

    await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: Text(setAbsolute ? 'Set Quantity' : 'Adjust Quantity'),
        content: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Product: ${p.name}',
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              Text(
                'Current quantity: ${p.stockQuantity}',
                style: const TextStyle(color: Colors.grey),
              ),
              const SizedBox(height: 16),
              TextFormField(
                decoration: InputDecoration(
                  labelText: setAbsolute
                      ? 'New quantity'
                      : 'Amount to add/subtract',
                  helperText: setAbsolute
                      ? 'Enter the exact quantity you want'
                      : 'Positive numbers add, negative numbers subtract',
                  border: const OutlineInputBorder(),
                ),
                keyboardType: TextInputType.numberWithOptions(
                  signed: !setAbsolute,
                  decimal: false,
                ),
                validator: (v) {
                  if (v == null || v.trim().isEmpty) return 'Required';
                  final parsed = int.tryParse(v.trim());
                  if (parsed == null) return 'Invalid number';

                  if (setAbsolute) {
                    if (parsed < 0) return 'Quantity cannot be negative';
                  } else {
                    // For manual adjust, check if the result would be negative
                    final resultingQty = p.stockQuantity + parsed;
                    if (resultingQty < 0) {
                      return 'Cannot reduce by ${parsed.abs()}. Only ${p.stockQuantity} available.';
                    }
                  }
                  return null;
                },
                onSaved: (v) => qtyText = v!.trim(),
                autofocus: true,
              ),
            ],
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
                final val = int.parse(qtyText);

                try {
                  final newQty = setAbsolute ? val : (p.stockQuantity + val);

                  // Additional safety check (should not be needed with improved validation)
                  if (newQty < 0) {
                    if (!context.mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Quantity cannot be negative'),
                        backgroundColor: Colors.red,
                      ),
                    );
                    return;
                  }

                  await _service.updateStock(p.id!, newQty);

                  if (!context.mounted) return;

                  Navigator.of(context).pop(true);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Quantity updated to $newQty'),
                      backgroundColor: Colors.green,
                    ),
                  );
                  _loadProducts();
                } catch (e) {
                  if (kDebugMode) print('Update stock error: $e');
                  if (!context.mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Failed to update quantity')),
                  );
                }
              }
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  Widget _buildTile(Product p) {
    final image = p.productImage;
    final isInactive = !p.isActive;
    Widget leading;

    if (image != null) {
      leading = CircleAvatar(
        backgroundImage: MemoryImage(image),
        foregroundColor: isInactive ? Colors.grey : null,
      );
    } else if (p.icon != null) {
      leading = CircleAvatar(
        backgroundColor: isInactive ? Colors.grey.shade300 : null,
        child: Icon(p.icon, color: isInactive ? Colors.grey : null),
      );
    } else {
      leading = CircleAvatar(
        backgroundColor: isInactive ? Colors.grey.shade300 : null,
        child: Icon(Icons.inventory_2, color: isInactive ? Colors.grey : null),
      );
    }

    return Opacity(
      opacity: isInactive ? 0.5 : 1.0,
      child: ListTile(
        leading: leading,
        title: Row(
          children: [
            Expanded(
              child: Text(
                p.name,
                style: TextStyle(
                  decoration: isInactive ? TextDecoration.lineThrough : null,
                  color: isInactive ? Colors.grey : null,
                ),
              ),
            ),
            if (!isInactive)
              LowStockBadge(product: p, threshold: _lowStockThreshold),
            if (!isInactive && p.stockQuantity <= _lowStockThreshold)
              const SizedBox(width: 8),
            if (isInactive)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: Colors.red.shade100,
                  borderRadius: BorderRadius.circular(4),
                  border: Border.all(color: Colors.red.shade300, width: 1),
                ),
                child: Text(
                  'INACTIVE',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                    color: Colors.red.shade700,
                  ),
                ),
              ),
          ],
        ),
        subtitle: Text(
          '${p.barcode}\n${p.stockQuantity} units\n₱${p.price.toStringAsFixed(2)}',
          style: TextStyle(color: isInactive ? Colors.grey : null),
        ),
        isThreeLine: true,
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            IconButton(
              icon: const Icon(Icons.remove_circle_outline),
              tooltip: 'Decrease by 1',
              onPressed: p.stockQuantity > 0 ? () => _updateStock(p, -1) : null,
            ),
            IconButton(
              icon: const Icon(Icons.add_circle_outline),
              tooltip: 'Increase by 1',
              onPressed: () => _updateStock(p, 1),
            ),
            PopupMenuButton<int>(
              onSelected: (v) async {
                if (kDebugMode) print('PopupMenu selected: $v');
                switch (v) {
                  case 1:
                    await _adjustQuantityDialog(p, setAbsolute: false);
                    break;
                  case 2:
                    await _adjustQuantityDialog(p, setAbsolute: true);
                    break;
                  case 3:
                    await _toggleActive(p);
                    break;
                }
              },
              itemBuilder: (context) => [
                const PopupMenuItem(
                  value: 1,
                  child: Row(
                    children: [
                      Icon(Icons.add_circle_outline, size: 20),
                      SizedBox(width: 8),
                      Text('Manual adjust'),
                    ],
                  ),
                ),
                const PopupMenuItem(
                  value: 2,
                  child: Row(
                    children: [
                      Icon(Icons.create, size: 20),
                      SizedBox(width: 8),
                      Text('Set absolute'),
                    ],
                  ),
                ),
                PopupMenuItem(
                  value: 3,
                  child: Row(
                    children: [
                      Icon(
                        p.isActive ? Icons.visibility_off : Icons.visibility,
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      Text(p.isActive ? 'Deactivate' : 'Activate'),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
        onTap: () => _showProductDetails(p),
      ),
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
            Row(
              children: [
                const Icon(Icons.qr_code, size: 16, color: Colors.grey),
                const SizedBox(width: 8),
                Text('${p.barcode}'),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                const Icon(Icons.inventory, size: 16, color: Colors.grey),
                const SizedBox(width: 8),
                Text('${p.stockQuantity} units'),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                const Icon(Icons.attach_money, size: 16, color: Colors.grey),
                const SizedBox(width: 8),
                Text('₱${p.price.toStringAsFixed(2)}'),
              ],
            ),
            const SizedBox(height: 8),
            if (p.description != null)
              Row(
                children: [
                  const Icon(Icons.description, size: 16, color: Colors.grey),
                  const SizedBox(width: 8),
                  Expanded(child: Text('${p.description}')),
                ],
              ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: NestedScrollView(
        headerSliverBuilder: (context, innerBoxIsScrolled) {
          return [
            SliverAppBar(
              title: const Text(
                'Inventory',
                style: TextStyle(color: Colors.white),
              ),
              iconTheme: IconThemeData(color: Colors.white),
              pinned: true,
              floating: true,
              backgroundColor: const Color(0xFF188654),
              titleTextStyle: TextStyle(
                color: Colors.white,
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
              foregroundColor: Colors.white,
              toolbarHeight: 80,
              leading: IconButton(
                icon: const Icon(Icons.arrow_back, color: Colors.white),
                onPressed: () => Navigator.pop(context),
              ),
            ),
          ];
        },
        body: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
              child: Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.1),
                      blurRadius: 4,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: TextField(
                  controller: _searchController,
                  decoration: InputDecoration(
                    hintText: 'Search products...',
                    border: InputBorder.none,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 14,
                    ),
                    prefixIcon: const Icon(Icons.search, color: Colors.grey),
                    suffixIcon:
                        _isSearching || _searchController.text.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.clear, color: Colors.grey),
                            onPressed: _clearSearch,
                          )
                        : null,
                  ),
                  onChanged: (_) => _filterProducts(),
                ),
              ),
            ),
            const SizedBox(height: 8),

            // Low Stock Notifications Section
            if (!_isSearching && _lowStockProducts.isNotEmpty)
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.amber[50],
                      border: Border(
                        left: BorderSide(color: Colors.amber[600]!, width: 4),
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.warning, color: Colors.amber[700], size: 20),
                        const SizedBox(width: 8),
                        Text(
                          'Low Stock Alerts (${_lowStockProducts.length})',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            color: Colors.amber[800],
                          ),
                        ),
                      ],
                    ),
                  ),
                  ..._lowStockProducts
                      .take(3)
                      .map(
                        (product) => LowStockNotification(
                          product: product,
                          threshold: _lowStockThreshold,
                          showAsCard: true,
                        ),
                      ),
                  if (_lowStockProducts.length > 3)
                    Container(
                      margin: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 8,
                      ),
                      child: Text(
                        'And ${_lowStockProducts.length - 3} more products with low stock...',
                        style: TextStyle(
                          color: Colors.amber[700],
                          fontStyle: FontStyle.italic,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  const SizedBox(height: 16),
                ],
              ),

            if (_isSearching && _filteredProducts.isNotEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Search results (${_filteredProducts.length})',
                      style: const TextStyle(fontSize: 12, color: Colors.grey),
                    ),
                    TextButton(
                      onPressed: _clearSearch,
                      child: const Text(
                        'Clear',
                        style: TextStyle(fontSize: 12),
                      ),
                    ),
                  ],
                ),
              ),
            const SizedBox(height: 4),

            if (_isFetching) const LinearProgressIndicator(minHeight: 3),
            Expanded(
              child: _isInitialLoading
                  ? const Center(child: CircularProgressIndicator())
                  : ((_isSearching ? _filteredProducts : _products).isEmpty
                        ? Center(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  _isSearching
                                      ? Icons.search_off
                                      : Icons.inventory_2_outlined,
                                  size: 64,
                                  color: Colors.grey,
                                ),
                                const SizedBox(height: 16),
                                Text(
                                  _isSearching
                                      ? 'No products found for "${_searchController.text}"'
                                      : 'No products yet. Use the + button to add.',
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                    fontSize: 16,
                                    color: Colors.grey,
                                  ),
                                ),
                                if (_isSearching)
                                  TextButton(
                                    onPressed: _clearSearch,
                                    child: const Text('Clear search'),
                                  ),
                              ],
                            ),
                          )
                        : RefreshIndicator(
                            onRefresh: () async => await _loadProducts(),
                            child: ListView.separated(
                              controller: _scrollController,
                              physics: const AlwaysScrollableScrollPhysics(),
                              padding: const EdgeInsets.only(bottom: 24),
                              itemCount: _isSearching
                                  ? _filteredProducts.length
                                  : _products.length,
                              separatorBuilder: (context, i) =>
                                  const Divider(height: 1),
                              itemBuilder: (context, i) => _buildTile(
                                _isSearching
                                    ? _filteredProducts[i]
                                    : _products[i],
                              ),
                            ),
                          )),
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _showAddProductDialog,
        tooltip: 'Add product',
        backgroundColor: const Color(0xFF188654),
        child: const Icon(Icons.add, color: Colors.white),
      ),
    );
  }
}
