import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'Todo/todo_item.dart';
import 'Todo/todo_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Hive.initFlutter();
  Hive.registerAdapter(TodoItemAdapter());
  await Hive.openBox<TodoItem>('todoBox');
  runApp(const MyApp());
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  ThemeMode _themeMode = ThemeMode.light;

  void _toggleTheme() {
    setState(() {
      _themeMode = _themeMode == ThemeMode.light
          ? ThemeMode.dark
          : ThemeMode.light;
    });
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'To-Do List',
      debugShowCheckedModeBanner: false,
      themeMode: _themeMode,
      theme: ThemeData(
        useMaterial3: true,
        colorSchemeSeed: Colors.teal,
        brightness: Brightness.light,
      ),
      darkTheme: ThemeData(
        useMaterial3: true,
        colorSchemeSeed: Colors.teal,
        brightness: Brightness.dark,
      ),
      home: const TodoListPage(),
    );
  }
}

enum Filter { all, completed, pending }

class TodoListPage extends StatefulWidget {
  const TodoListPage({super.key});

  @override
  State<TodoListPage> createState() => _TodoListPageState();
}

class _TodoListPageState extends State<TodoListPage> {
  final TextEditingController _controller = TextEditingController();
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

  void _addTodo() {
    _controller.clear();
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Add Task'),
        content: TextField(
          controller: _controller,
          decoration: const InputDecoration(
            hintText: 'Enter task title...',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              if (_controller.text.trim().isEmpty) return;
              await _todoService.addItem(
                TodoItem(title: _controller.text.trim(), isCompleted: false),
              );
              Navigator.pop(context);
            },
            child: const Text('Add'),
          ),
        ],
      ),
    );
  }

  void _editTodoDialog(TodoItem todo, int index) {
    _controller.text = todo.title;
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Edit Task'),
        content: TextField(
          controller: _controller,
          decoration: const InputDecoration(border: OutlineInputBorder()),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              if (_controller.text.trim().isEmpty) return;
              await _todoService.updateTitle(
                todo,
                index,
                _controller.text.trim(),
              );
              Navigator.pop(context);
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  Future<void> _onReorder(int oldIndex, int newIndex) async {
    final box = Hive.box<TodoItem>('todoBox');
    final todos = box.values.toList();
    if (oldIndex < newIndex) newIndex--;

    final moved = todos.removeAt(oldIndex);
    todos.insert(newIndex, moved);

    await box.clear();
    await box.addAll(todos);
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final box = Hive.box<TodoItem>('todoBox');

    return Scaffold(
      appBar: AppBar(
        title: const Text('My To-Do List 📝'),
        centerTitle: true,
        actions: [
          PopupMenuButton<Filter>(
            initialValue: _filter,
            onSelected: (f) => setState(() => _filter = f),
            itemBuilder: (context) => const [
              PopupMenuItem(value: Filter.all, child: Text('All')),
              PopupMenuItem(value: Filter.completed, child: Text('Completed')),
              PopupMenuItem(value: Filter.pending, child: Text('Pending')),
            ],
          ),
        ],
      ),
      body: ValueListenableBuilder(
        valueListenable: box.listenable(),
        builder: (context, Box<TodoItem> box, _) {
          final todos = _filterTodos(box);
          if (todos.isEmpty) {
            return const Center(
              child: Text(
                'No tasks yet — add one!',
                style: TextStyle(fontSize: 18, color: Colors.grey),
              ),
            );
          }

          return ReorderableListView.builder(
            padding: const EdgeInsets.all(12),
            itemCount: todos.length,
            onReorder: _onReorder,
            itemBuilder: (context, index) {
              final todo = todos[index];
              final actualIndex = box.values.toList().indexOf(todo);

              return Dismissible(
                key: ValueKey(todo.title + index.toString()),
                direction: DismissDirection.endToStart,
                background: Container(
                  decoration: BoxDecoration(
                    color: Colors.red.shade400,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  alignment: Alignment.centerRight,
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: const Icon(Icons.delete, color: Colors.white),
                ),
                onDismissed: (_) => _todoService.deleteTodo(actualIndex),
                child: Card(
                  key: ValueKey(todo),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  elevation: 2,
                  child: ListTile(
                    leading: Checkbox(
                      value: todo.isCompleted,
                      activeColor: Colors.teal,
                      onChanged: (val) =>
                          _todoService.updateIsCompleted(todo, actualIndex),
                    ),
                    title: Text(
                      todo.title,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w500,
                        decoration: todo.isCompleted
                            ? TextDecoration.lineThrough
                            : TextDecoration.none,
                        color: todo.isCompleted ? Colors.grey : Colors.black87,
                      ),
                    ),
                    trailing: IconButton(
                      icon: const Icon(Icons.edit, color: Colors.blue),
                      onPressed: () => _editTodoDialog(todo, actualIndex),
                    ),
                  ),
                ),
              );
            },
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _addTodo,
        label: const Text("Add Task"),
        icon: const Icon(Icons.add),
      ),
    );
  }
}
