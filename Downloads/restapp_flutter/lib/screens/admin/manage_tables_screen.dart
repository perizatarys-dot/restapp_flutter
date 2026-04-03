import 'package:flutter/material.dart';

import '../../models/restaurant_table.dart';
import '../../services/local_table_store.dart';

class ManageTablesScreen extends StatefulWidget {
  const ManageTablesScreen({
    super.key,
    required this.tableStore,
    required this.restaurantId,
  });

  final LocalTableStore tableStore;
  final String restaurantId;

  @override
  State<ManageTablesScreen> createState() => _ManageTablesScreenState();
}

class _ManageTablesScreenState extends State<ManageTablesScreen> {
  final ScrollController _scrollController = ScrollController();
  final FocusNode _countFocusNode = FocusNode();
  final TextEditingController _countController = TextEditingController(text: '1');
  final TextEditingController _labelController = TextEditingController(text: 'Table');
  final TextEditingController _seatsController = TextEditingController(text: '4');

  String _selectedType = 'Standard';

  @override
  void dispose() {
    _scrollController.dispose();
    _countFocusNode.dispose();
    _countController.dispose();
    _labelController.dispose();
    _seatsController.dispose();
    super.dispose();
  }

  void _focusCreateForm() {
    if (_scrollController.hasClients) {
      _scrollController.animateTo(
        0,
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOut,
      );
    }
    _countFocusNode.requestFocus();
  }

  void _saveTables() {
    final count = int.tryParse(_countController.text.trim());
    final seats = int.tryParse(_seatsController.text.trim());
    final baseLabel = _labelController.text.trim();

    if (count == null || count < 1 || seats == null || seats < 1 || baseLabel.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter valid table count, name, and seats')),
      );
      return;
    }

    widget.tableStore.addTables(
      restaurantId: widget.restaurantId,
      baseLabel: baseLabel,
      count: count,
      seats: seats,
      type: _selectedType,
    );

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('$count ${count == 1 ? 'table' : 'tables'} added'),
      ),
    );

    setState(() {
      _countController.text = '1';
      _labelController.text = 'Table';
      _seatsController.text = '4';
      _selectedType = 'Standard';
    });
  }

  Future<void> _showEditTableDialog(RestaurantTable table) async {
    final labelController = TextEditingController(text: table.label);
    final seatsController = TextEditingController(text: table.seats.toString());
    String selectedType = table.type;
    bool isAvailable = table.isAvailable;

    await showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (innerContext, setDialogState) {
            return Dialog(
              insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Edit ${table.label}',
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: labelController,
                      decoration: const InputDecoration(labelText: 'Table name'),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: seatsController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(labelText: 'Seats'),
                    ),
                    const SizedBox(height: 16),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: _tableTypes.map((type) {
                        return ChoiceChip(
                          label: Text(type),
                          selected: selectedType == type,
                          onSelected: (_) => setDialogState(() => selectedType = type),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 12),
                    SwitchListTile(
                      value: isAvailable,
                      contentPadding: EdgeInsets.zero,
                      onChanged: (value) => setDialogState(() => isAvailable = value),
                      title: const Text('Available for booking'),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: TextButton(
                            onPressed: () => Navigator.pop(dialogContext),
                            child: const Text('Cancel'),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: ElevatedButton(
                            onPressed: () {
                              final seats = int.tryParse(seatsController.text.trim());
                              final label = labelController.text.trim();
                              if (seats == null || seats < 1 || label.isEmpty) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text('Enter a valid name and seat count'),
                                  ),
                                );
                                return;
                              }

                              widget.tableStore.updateTable(
                                table.copyWith(
                                  label: label,
                                  seats: seats,
                                  type: selectedType,
                                  isAvailable: isAvailable,
                                ),
                              );
                              Navigator.pop(dialogContext);
                            },
                            child: const Text('Update Table'),
                          ),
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

    labelController.dispose();
    seatsController.dispose();
  }

  Future<void> _confirmDelete(RestaurantTable table) async {
    final shouldDelete = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete table'),
        content: Text('Remove ${table.label} from your layout?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Keep'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (shouldDelete == true) {
      widget.tableStore.deleteTable(table.id);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${table.label} deleted')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Manage Tables')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _focusCreateForm,
        icon: const Icon(Icons.add),
        label: const Text('Add Tables'),
      ),
      body: AnimatedBuilder(
        animation: widget.tableStore,
        builder: (context, _) {
          final tables = widget.tableStore.tablesForRestaurant(widget.restaurantId);
          final available = tables.where((table) => table.isAvailable).length;

          return ListView(
            controller: _scrollController,
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 100),
            children: [
              _HeroCard(
                totalTables: tables.length,
                availableTables: available,
                onAddTables: _focusCreateForm,
              ),
              const SizedBox(height: 20),
              _CreateTablesCard(
                countController: _countController,
                countFocusNode: _countFocusNode,
                labelController: _labelController,
                seatsController: _seatsController,
                selectedType: _selectedType,
                onTypeSelected: (type) => setState(() => _selectedType = type),
                onSave: _saveTables,
              ),
              const SizedBox(height: 20),
              if (tables.isEmpty)
                _EmptyState(onAddTables: _focusCreateForm)
              else ...[
                Text(
                  'Your table layout',
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                const SizedBox(height: 8),
                Text(
                  'Create real table names like Table 1, Window 2, or VIP Booth 1, then control availability for customer bookings.',
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
                const SizedBox(height: 16),
                ...tables.map(
                  (table) => Padding(
                    padding: const EdgeInsets.only(bottom: 14),
                    child: _TableCard(
                      table: table,
                      onToggleAvailability: () {
                        widget.tableStore.toggleTableAvailability(table.id);
                        final updated = widget.tableStore
                            .tablesForRestaurant(widget.restaurantId)
                            .firstWhere((item) => item.id == table.id);
                        final status = updated.isAvailable ? 'available' : 'occupied';
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text('${updated.label} is now $status')),
                        );
                      },
                      onEdit: () => _showEditTableDialog(table),
                      onDelete: () => _confirmDelete(table),
                    ),
                  ),
                ),
              ],
            ],
          );
        },
      ),
    );
  }
}

const List<String> _tableTypes = <String>[
  'Standard',
  'Window',
  'VIP',
  'Family',
  'Outdoor',
  'Booth',
];

class _CreateTablesCard extends StatelessWidget {
  const _CreateTablesCard({
    required this.countController,
    required this.countFocusNode,
    required this.labelController,
    required this.seatsController,
    required this.selectedType,
    required this.onTypeSelected,
    required this.onSave,
  });

  final TextEditingController countController;
  final FocusNode countFocusNode;
  final TextEditingController labelController;
  final TextEditingController seatsController;
  final String selectedType;
  final ValueChanged<String> onTypeSelected;
  final VoidCallback onSave;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: const Color(0xFFF0E6DB)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x11000000),
            blurRadius: 18,
            offset: Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Add your tables',
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          const SizedBox(height: 8),
          Text(
            'Tell us how many tables you have for this area, then save them directly here.',
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          const SizedBox(height: 18),
          TextField(
            controller: countController,
            focusNode: countFocusNode,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(
              labelText: 'How many tables?',
              hintText: 'For example: 4',
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: labelController,
            decoration: const InputDecoration(
              labelText: 'Base table name',
              hintText: 'Table, Window, VIP Booth',
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: seatsController,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(
              labelText: 'Seats per table',
              hintText: 'For example: 4',
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'Table style',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: _tableTypes.map((type) {
              return ChoiceChip(
                label: Text(type),
                selected: selectedType == type,
                onSelected: (_) => onTypeSelected(type),
              );
            }).toList(),
          ),
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: onSave,
              child: const Text('Save Tables'),
            ),
          ),
        ],
      ),
    );
  }
}

class _HeroCard extends StatelessWidget {
  const _HeroCard({
    required this.totalTables,
    required this.availableTables,
    required this.onAddTables,
  });

  final int totalTables;
  final int availableTables;
  final VoidCallback onAddTables;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        gradient: const LinearGradient(
          colors: <Color>[Color(0xFF7D5331), Color(0xFFB07A4D)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Build your floor setup',
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                ),
          ),
          const SizedBox(height: 8),
          Text(
            'Add real tables and give customers better choices like Window or VIP seating.',
            style: TextStyle(color: Colors.white.withValues(alpha: 0.92)),
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: _HeroStat(
                  label: 'Total tables',
                  value: '$totalTables',
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _HeroStat(
                  label: 'Available now',
                  value: '$availableTables',
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          OutlinedButton.icon(
            onPressed: onAddTables,
            style: OutlinedButton.styleFrom(
              foregroundColor: Colors.white,
              side: BorderSide(color: Colors.white.withValues(alpha: 0.5)),
            ),
            icon: const Icon(Icons.add_circle_outline),
            label: const Text('Use Form Below'),
          ),
        ],
      ),
    );
  }
}

class _HeroStat extends StatelessWidget {
  const _HeroStat({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(color: Colors.white70)),
          const SizedBox(height: 6),
          Text(
            value,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 28,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _TableCard extends StatelessWidget {
  const _TableCard({
    required this.table,
    required this.onToggleAvailability,
    required this.onEdit,
    required this.onDelete,
  });

  final RestaurantTable table;
  final VoidCallback onToggleAvailability;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: const Color(0xFFF0E6DB)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x11000000),
            blurRadius: 18,
            offset: Offset(0, 8),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF6EBDD),
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: const Icon(Icons.table_restaurant_outlined),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        table.label,
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      const SizedBox(height: 4),
                      Text('${table.type} • ${table.seats} seats'),
                    ],
                  ),
                ),
                Chip(
                  label: Text(table.isAvailable ? 'Available' : 'Occupied'),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: onEdit,
                    icon: const Icon(Icons.edit_outlined),
                    label: const Text('Edit'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: onToggleAvailability,
                    icon: Icon(
                      table.isAvailable
                          ? Icons.visibility_off_outlined
                          : Icons.check_circle_outline,
                    ),
                    label: Text(table.isAvailable ? 'Mark Occupied' : 'Make Available'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                onPressed: onDelete,
                icon: const Icon(Icons.delete_outline),
                label: const Text('Delete'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({required this.onAddTables});

  final VoidCallback onAddTables;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: const Color(0xFFF0E6DB)),
      ),
      child: Column(
        children: [
          const Icon(Icons.table_bar_outlined, size: 56, color: Color(0xFF7D5331)),
          const SizedBox(height: 12),
          Text(
            'No tables yet',
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          const SizedBox(height: 8),
          Text(
            'Add your real restaurant tables first so customers can choose seating like Window, VIP, or Family.',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          const SizedBox(height: 18),
          ElevatedButton.icon(
            onPressed: onAddTables,
            icon: const Icon(Icons.add),
            label: const Text('Create Tables'),
          ),
        ],
      ),
    );
  }
}
