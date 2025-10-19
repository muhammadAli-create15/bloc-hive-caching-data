import 'package:bloc_hive_caching_data/Todo/todo_item.dart';
import 'package:bloc_hive_caching_data/Todo/todo_service.dart';
import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Hive.initFlutter();

  // Register the Todo adapter
  Hive.registerAdapter(TodoItemAdapter());

  await Hive.openBox<TodoItem>('todoBox');

  runApp(MyApp());
}

class MyApp extends StatelessWidget {
  MyApp({Key? key}) : super(key: key);

  final TodoService _todoService = TodoService();

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      home: FutureBuilder(
        future: _todoService.getAllTodos(),
        builder:
            (BuildContext context, AsyncSnapshot<List<TodoItem>> snapshot) {
              if (snapshot.connectionState == ConnectionState.done) {
                return TodoListPage();
              } else {
                return const Center(child: CircularProgressIndicator());
              }
            },
      ),
    );
  }
}

enum Filter { all, completed, pending }

class TodoListPage extends StatefulWidget {
  const TodoListPage({Key? key}) : super(key: key);

  @override
  State<TodoListPage> createState() => _TodoListPageState();
}

class _TodoListPageState extends State<TodoListPage> {
  final TextEditingController _textEditingController = TextEditingController();
  final TodoService _todoService = TodoService();
  Filter _filter = Filter.all;

  List<TodoItem> _filterTodos(Box<TodoItem> box) {
    final todos = box.values.toList();
    switch (_filter) {
      case Filter.completed:
        return todos.where((t) => t.isCompleted).toList();
      case Filter.pending:
        return todos.where((t) => !t.isCompleted).toList();
      default:
        return todos;
    }
  }

  void _showAddDialog() {
    _textEditingController.clear();
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Add Todo Item'),
          content: TextField(controller: _textEditingController),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () async {
                final todo = TodoItem(
                  title: _textEditingController.text,
                  isCompleted: false,
                );
                await _todoService.addItem(todo);
                Navigator.pop(context);
              },
              child: const Text('Add'),
            ),
          ],
        );
      },
    );
  }

  void _showEditDialog(TodoItem todo, int index) {
    _textEditingController.text = todo.title;
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Edit Todo'),
          content: TextField(controller: _textEditingController),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () async {
                await _todoService.updateTitle(
                  todo,
                  index,
                  _textEditingController.text,
                );
                Navigator.pop(context);
              },
              child: const Text('Save'),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('My To-Do List'),
        centerTitle: true,
        actions: [
          PopupMenuButton<Filter>(
            initialValue: _filter,
            onSelected: (Filter value) => setState(() => _filter = value),
            itemBuilder: (context) => const [
              PopupMenuItem(value: Filter.all, child: Text('All')),
              PopupMenuItem(value: Filter.completed, child: Text('Completed')),
              PopupMenuItem(value: Filter.pending, child: Text('Pending')),
            ],
          ),
        ],
      ),
      body: ValueListenableBuilder(
        valueListenable: Hive.box<TodoItem>('todoBox').listenable(),
        builder: (context, Box<TodoItem> box, _) {
          final todos = _filterTodos(box);
          if (todos.isEmpty) {
            return const Center(
              child: Text(
                'No tasks yet',
                style: TextStyle(fontSize: 18, color: Colors.grey),
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(12),
            itemCount: todos.length,
            itemBuilder: (context, index) {
              final todo = todos[index];
              final actualIndex = box.values.toList().indexOf(todo);

              return AnimatedContainer(
                duration: const Duration(milliseconds: 300),
                margin: const EdgeInsets.symmetric(vertical: 6),
                child: Card(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  elevation: 4,
                  child: ListTile(
                    leading: Checkbox(
                      activeColor: Colors.teal,
                      value: todo.isCompleted,
                      onChanged: (val) {
                        _todoService.updateIsCompleted(todo, actualIndex);
                      },
                    ),
                    title: Text(
                      todo.title,
                      style: TextStyle(
                        fontSize: 16,
                        decoration: todo.isCompleted
                            ? TextDecoration.lineThrough
                            : TextDecoration.none,
                      ),
                    ),
                    trailing: Wrap(
                      spacing: 6,
                      children: [
                        IconButton(
                          icon: const Icon(Icons.edit, color: Colors.blue),
                          onPressed: () => _showEditDialog(todo, actualIndex),
                        ),
                        IconButton(
                          icon: const Icon(Icons.delete, color: Colors.red),
                          onPressed: () => _todoService.deleteTodo(actualIndex),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _showAddDialog,
        backgroundColor: Colors.teal,
        child: const Icon(Icons.add),
      ),
    );
  }
}
