import 'package:flutter/material.dart';

class PartyPage extends StatefulWidget {
  const PartyPage({super.key});
  @override
  State<PartyPage> createState() => _PartyPageState();
}

class _PartyPageState extends State<PartyPage> {
  final search = TextEditingController();
  final parties = const [
    'Maa Medical Store',
    'Sharma Medical',
    'City Pharma',
    'Gupta Medical',
    'Life Care Store',
  ];
  @override
  void dispose() {
    search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final visible = parties
        .where((p) => p.toLowerCase().contains(search.text.toLowerCase()))
        .toList();
    return Scaffold(
      appBar: AppBar(title: const Text('Parties / Customers')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: TextField(
              controller: search,
              onChanged: (_) => setState(() {}),
              decoration: const InputDecoration(
                prefixIcon: Icon(Icons.search),
                hintText: 'Search party...',
              ),
            ),
          ),
          Expanded(
            child: ListView.builder(
              itemCount: visible.length,
              itemBuilder: (_, i) => Card(
                elevation: 0,
                margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                child: ListTile(
                  leading: const CircleAvatar(child: Icon(Icons.storefront)),
                  title: Text(
                    visible[i],
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  subtitle: const Text('Patna, Bihar'),
                  trailing: const Icon(Icons.chevron_right),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
