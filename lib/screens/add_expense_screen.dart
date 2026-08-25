import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';
import '../models/expense.dart';
import '../providers/expense_provider.dart';

class AddExpenseScreen extends StatefulWidget {
  final Expense? expense;

  const AddExpenseScreen({super.key, this.expense});

  @override
  State<AddExpenseScreen> createState() => _AddExpenseScreenState();
}

class _AddExpenseScreenState extends State<AddExpenseScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _amountController = TextEditingController();
  DateTime _selectedDate = DateTime.now();
  String _category = 'Food';
  String _currency = 'USD';
  String _paymentMethod = 'Card';
  bool _isRecurring = false;
  bool _isIncome = false;
  final _splitWithController = TextEditingController();
  int _splitTotal = 1;

  bool get _isEditing => widget.expense != null;

  final List<String> _categories = [
    'Food', 'Transport', 'Bills', 'Entertainment', 'Shopping', 'Health', 'Travel', 'Salary', 'Other'
  ];

  @override
  void initState() {
    super.initState();
    final expense = widget.expense;
    if (expense != null) {
      _titleController.text = expense.title;
      _amountController.text = expense.amount.toStringAsFixed(2);
      _selectedDate = expense.date;
      _category = expense.category;
      _currency = expense.currency;
      _paymentMethod = expense.paymentMethod;
      _isRecurring = expense.isRecurring;
      _isIncome = expense.isIncome;
      _splitWithController.text = expense.splitWith ?? '';
      _splitTotal = expense.splitTotal;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(_isEditing ? 'Edit transaction' : 'Add transaction')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              TextFormField(
                controller: _titleController,
                decoration: const InputDecoration(
                  labelText: 'Title',
                  prefixIcon: Icon(Icons.description),
                  border: OutlineInputBorder(),
                ),
                validator: (v) => v!.isEmpty ? 'Enter a title' : null,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _amountController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Amount',
                  prefixIcon: Icon(Icons.attach_money),
                  border: OutlineInputBorder(),
                ),
                validator: (v) {
                  if (v!.isEmpty) return 'Enter an amount';
                  if (double.tryParse(v) == null) return 'Enter a valid number';
                  return null;
                },
              ),
              const SizedBox(height: 16),
              SwitchListTile.adaptive(
                contentPadding: EdgeInsets.zero,
                title: const Text('Income'),
                subtitle: const Text('Include this in net savings'),
                value: _isIncome,
                onChanged: (value) => setState(() => _isIncome = value),
              ),
              const SizedBox(height: 8),
              DropdownButtonFormField<String>(
                initialValue: _category,
                decoration: const InputDecoration(
                  labelText: 'Category',
                  border: OutlineInputBorder(),
                ),
                items: _categories.map((c) =>
                  DropdownMenuItem(value: c, child: Text(c))
                ).toList(),
                onChanged: (v) => setState(() => _category = v!),
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                initialValue: _paymentMethod,
                decoration: const InputDecoration(labelText: 'Payment method', border: OutlineInputBorder()),
                items: const ['Cash', 'M-Pesa', 'Bank', 'Card', 'PayPal']
                    .map((method) => DropdownMenuItem(value: method, child: Text(method)))
                    .toList(),
                onChanged: (value) => setState(() => _paymentMethod = value ?? _paymentMethod),
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                initialValue: _currency,
                decoration: const InputDecoration(
                  labelText: 'Currency',
                  border: OutlineInputBorder(),
                ),
                items: const ['USD', 'EUR', 'GBP', 'KES', 'CAD']
                    .map((currency) => DropdownMenuItem(value: currency, child: Text(currency)))
                    .toList(),
                onChanged: (value) => setState(() => _currency = value ?? _currency),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _splitWithController,
                      decoration: const InputDecoration(
                        labelText: 'Shared with (optional)',
                        prefixIcon: Icon(Icons.group_outlined),
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  SizedBox(
                    width: 112,
                    child: DropdownButtonFormField<int>(
                      initialValue: _splitTotal,
                      decoration: const InputDecoration(labelText: 'People'),
                      items: [1, 2, 3, 4, 5]
                          .map((count) => DropdownMenuItem(value: count, child: Text('$count')))
                          .toList(),
                      onChanged: (value) => setState(() => _splitTotal = value ?? 1),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              ListTile(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                  side: BorderSide(color: Colors.grey.shade400),
                ),
                leading: const Icon(Icons.calendar_today),
                title: Text(DateFormat.yMMMd().format(_selectedDate)),
                trailing: const Icon(Icons.chevron_right),
                onTap: () async {
                  final date = await showDatePicker(
                    context: context,
                    initialDate: _selectedDate,
                    firstDate: DateTime(2020),
                    lastDate: DateTime.now(),
                  );
                  if (date != null) setState(() => _selectedDate = date);
                },
              ),
              const SizedBox(height: 16),
              SwitchListTile.adaptive(
                contentPadding: EdgeInsets.zero,
                title: const Text('Recurring monthly expense'),
                subtitle: const Text('Auto-add for every month'),
                value: _isRecurring,
                onChanged: (value) => setState(() => _isRecurring = value),
              ),
              const Spacer(),
              SizedBox(
                width: double.infinity,
                height: 50,
                child: FilledButton(
                  onPressed: _saveExpense,
                  child: Text(_isEditing ? 'Save changes' : 'Save transaction', style: const TextStyle(fontSize: 16)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _saveExpense() {
    if (!_formKey.currentState!.validate()) return;

    final expense = Expense(
      id: widget.expense?.id ?? const Uuid().v4(),
      title: _titleController.text,
      amount: double.parse(_amountController.text),
      date: _selectedDate,
      category: _category,
      isRecurring: _isRecurring,
      isIncome: _isIncome,
      currency: _currency,
      splitWith: _splitWithController.text.trim().isEmpty ? null : _splitWithController.text.trim(),
      splitTotal: _splitTotal,
      paymentMethod: _paymentMethod,
    );

    final provider = context.read<ExpenseProvider>();
    if (_isEditing) {
      provider.updateExpense(expense);
    } else {
      provider.addExpense(expense);
      provider.syncRecurringExpenses();
    }
    Navigator.pop(context);
  }

  @override
  void dispose() {
    _titleController.dispose();
    _amountController.dispose();
    _splitWithController.dispose();
    super.dispose();
  }
}