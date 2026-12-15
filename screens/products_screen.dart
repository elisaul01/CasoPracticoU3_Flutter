import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:http/http.dart' as http;

import 'chat_screen.dart';

class ProductsScreen extends StatefulWidget {
  final String token;
  final String username;
  final VoidCallback onLogout;

  const ProductsScreen({
    super.key,
    required this.token,
    required this.username,
    required this.onLogout,
  });

  @override
  State<ProductsScreen> createState() => _ProductsScreenState();
}

class _ProductsScreenState extends State<ProductsScreen> {
  static const String HOST = "http://10.0.2.2:3000";

  List<dynamic> products = [];
  bool loading = true;
  bool submitting = false;
  String cntProducts = "0";

  final _nameCtrl = TextEditingController();
  final _priceCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    loadProducts();
    getMeStats();
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _priceCtrl.dispose();
    super.dispose();
  }

  void showMsg(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> getMeStats() async {
    final uri = Uri.parse("$HOST/users/me/stats");
    try {
      final res = await http.get(
        uri,
        headers: {"Authorization": "Bearer ${widget.token}"},
      );

      if (res.statusCode == 200) {
        setState(() {
          cntProducts = jsonDecode(res.body)['data'].toString();
        });
      } else {
        showMsg("Failed to get stats: ${res.statusCode}");
      }
    } catch (e) {
      showMsg("An error occurred: $e");
    }
  }

  Future<void> loadProducts() async {
    final uri = Uri.parse("$HOST/products");
    try {
      final res = await http.get(
        uri,
        headers: {"Authorization": "Bearer ${widget.token}"},
      );

      if (res.statusCode == 200) {
        setState(() {
          products = jsonDecode(res.body);
          loading = false;
        });
      } else {
        showMsg("Failed to load products: ${res.statusCode}");
      }
    } catch (e) {
      showMsg("An error occurred: $e");
    } finally {
      setState(() => loading = false);
    }
  }

  Future<void> createProduct() async {
    final name = _nameCtrl.text.trim();
    final price = int.tryParse(_priceCtrl.text);

    if (name.isEmpty || price == null) {
      showMsg("Nombre o precio inválido");
      return;
    }

    setState(() => submitting = true);

    try {
      final res = await http.post(
        Uri.parse("$HOST/products"),
        headers: {
          "Authorization": "Bearer ${widget.token}",
          "Content-Type": "application/json",
        },
        body: jsonEncode({"name": name, "price": price}),
      );

      if (res.statusCode == 200) {
        _nameCtrl.clear();
        _priceCtrl.clear();
        await loadProducts();
        await getMeStats();

        showMsg("Producto agregado");
      } else {
        throw Exception();
      }
    } catch (_) {
      showMsg("Error creando producto");
    } finally {
      setState(() => submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text("Productos (${widget.username} - $cntProducts)"),
        actions: [
          IconButton(
            icon: const Icon(Icons.chat),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => ChatScreen(
                    username: widget.username,
                    token: widget.token,
                  ),
                ),
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: widget.onLogout,
          ),
        ],
      ),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  /// TABLA
                  Expanded(
                    child: SingleChildScrollView(
                      child: DataTable(
                        columns: const [
                          DataColumn(label: Text("ID")),
                          DataColumn(label: Text("Nombre")),
                          DataColumn(label: Text("Precio")),
                          DataColumn(label: Text("Creado por")),
                        ],
                        rows: products
                            .map(
                              (p) => DataRow(
                                cells: [
                                  DataCell(Text(p["id"].toString())),
                                  DataCell(Text(p["name"])),
                                  DataCell(Text("\$${p["price"]}")),
                                  DataCell(Text(p["username"])),
                                ],
                              ),
                            )
                            .toList(),
                      ),
                    ),
                  ),

                  const Divider(),

                  /// FORMULARIO
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _nameCtrl,
                          decoration: const InputDecoration(
                            labelText: "Nombre",
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TextField(
                          controller: _priceCtrl,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                            labelText: "Precio",
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      ElevatedButton(
                        onPressed: submitting ? null : createProduct,
                        child: submitting
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : const Text("Agregar"),
                      ),
                    ],
                  ),
                ],
              ),
            ),
    );
  }

  // @override
  // Widget build(BuildContext context) {
  //   return Scaffold(
  //     appBar: AppBar(title: const Text("Products")),
  //     body: loading
  //         ? const Center(child: CircularProgressIndicator())
  //         : ListView.builder(
  //             itemCount: products.length,
  //             itemBuilder: (context, index) {
  //               final product = products[index];
  //               return ListTile(
  //                 title: Text(product['name']),
  //                 subtitle: Text("\$${product['price']}"),
  //               );
  //             },
  //           ),
  //   );
  // }
}
