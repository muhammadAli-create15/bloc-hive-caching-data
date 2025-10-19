import 'package:bloc_hive_caching_data/Todo/todo_item.dart';
import 'package:hive/hive.dart';

class TodoService {
  final String _boxName = "todoBox";

  Future<Box<TodoItem>> get _box async =>
      await Hive.openBox<TodoItem>(_boxName);
  //Adding the item into the box
  Future<void> addItem(TodoItem todoItem) async {
    var box = await _box;

    await box.add(todoItem);
  }

  //listing all the todo items
  Future<List<TodoItem>> getAllTodos() async {
    var box = await _box;
    return box.values.toList();
  }

  //Deleting any item we want
  Future<void> deleteTodo(int index) async {
    var box = await _box;
    await box.deleteAt(index);
  }

  //Updating an item from the list
  Future<void> updateIsCompleted(TodoItem todoItem, int index) async {
    var box = await _box;
    todoItem.isCompleted = !todoItem.isCompleted;
    await box.put(index, todoItem);
  }

  //Update title
  Future<void> updateTitle(
    TodoItem todoItem,
    int index,
    String newTitle,
  ) async {
    var box = await _box;
    todoItem = TodoItem(title: newTitle, isCompleted: todoItem.isCompleted);
    await box.putAt(index, todoItem);
  }
}
