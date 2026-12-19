import 'package:material_ui/material_ui.dart';
import 'database_helper.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // LOGIC: open (or create) the database before the app runs
  await DatabaseHelper.instance.initDatabase();
  runApp(const MyApp());
}

// STATIC: root widget, sets up MaterialApp and the home screen
class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'My Study Planner',
      debugShowCheckedModeBanner: false,
      home: StudyPlannerPage(),
    );
  }
}

// STATE: the screen is stateful because the goal list changes at runtime
class StudyPlannerPage extends StatefulWidget {
  const StudyPlannerPage({super.key});

  @override
  State<StudyPlannerPage> createState() {
    return StudyPlannerPageState();
  }
}

class StudyPlannerPageState extends State<StudyPlannerPage> {
  // LOGIC: all goals live here. Each goal is a Map with id, subject, hours, done.
  List<Map<String, dynamic>> goals = [];

  // LOGIC: handle to the database helper
  final DatabaseHelper db = DatabaseHelper.instance;

  // LOGIC: true while saved goals are being loaded from the database
  bool isLoading = true;

  // LOGIC: load saved goals when the screen first opens
  @override
  void initState() {
    super.initState();
    loadGoals();
  }

  // LOGIC: read all goals from the database and show them
  Future<void> loadGoals() async {
    List<Map<String, dynamic>> savedGoals = await db.getGoals();
    if (!mounted) {
      return;
    }
    setState(() {
      goals = savedGoals;
      isLoading = false;
    });
  }

  // LOGIC: total planned hours across all goals
  int get totalHours {
    return goals.fold<int>(0, (sum, goal) => sum + (goal['hours'] as int));
  }

  // LOGIC: number of goals marked as done
  int get completedGoals {
    return goals.where((goal) => goal['done'] == true).length;
  }

  // LOGIC: number of goals still remaining
  int get remainingGoals {
    return goals.where((goal) => goal['done'] != true).length;
  }

  // LOGIC: open the second screen and add the returned goal to the list
  Future<void> openAddGoalScreen() async {
    final Map<String, dynamic>? newGoal =
        await Navigator.push<Map<String, dynamic>>(
      context,
      MaterialPageRoute(builder: (context) => const AddGoalScreen()),
    );
    // CONNECTION: result is ignored when the user pressed back
    if (newGoal == null) {
      return;
    }
    // LOGIC: save the goal in the database first, then keep its new id in memory
    int id = await db.insertGoal(newGoal);
    if (!mounted) {
      return;
    }
    setState(() {
      goals.add({
        'id': id,
        'subject': newGoal['subject'],
        'hours': newGoal['hours'],
        'done': false,
      });
    });
  }

  // LOGIC: mark one goal as done (or not done) in the database and on screen
  Future<void> toggleDone(int index) async {
    Map<String, dynamic> goal = goals[index];
    int id = goal['id'] as int;
    bool newDone = goal['done'] != true;
    await db.updateGoal(id, newDone);
    if (!mounted) {
      return;
    }
    setState(() {
      goal['done'] = newDone;
    });
  }

  // LOGIC: delete one goal from the database and from the list
  Future<void> deleteGoal(int index) async {
    int id = goals[index]['id'] as int;
    await db.deleteGoal(id);
    if (!mounted) {
      return;
    }
    setState(() {
      goals.removeAt(index);
    });
  }

  @override
  Widget build(BuildContext context) {
    // STATIC: page layout (Scaffold + AppBar + heading + stats + list + FAB)
    return Scaffold(
      appBar: AppBar(
        title: Text('My Study Planner'),
      ),
      body: Padding(
        padding: EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // STATIC: heading above the list
            Text(
              'My Study Goals',
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
            ),
            SizedBox(height: 4),
            // CONNECTION: the summary line reads the goals data
            Text(
              '${goals.length} goals planned',
              style: TextStyle(fontSize: 14, color: Colors.grey),
            ),
            SizedBox(height: 16),
            // CONNECTION: summary cards read the getters and update with setState
            Row(
              children: [
                Expanded(
                  child: StatCard(label: 'Total hours', value: '$totalHours'),
                ),
                SizedBox(width: 8),
                Expanded(
                  child: StatCard(
                    label: 'Completed goals',
                    value: '$completedGoals',
                  ),
                ),
                SizedBox(width: 8),
                Expanded(
                  child: StatCard(
                    label: 'Remaining goals',
                    value: '$remainingGoals',
                  ),
                ),
              ],
            ),
            SizedBox(height: 16),
            // CONNECTION: ListView.builder renders the goals data
            Expanded(
              child: isLoading
                  ? Center(child: CircularProgressIndicator())
                  : goals.isEmpty
                      ? Center(child: Text('No goals yet. Tap + to add one.'))
                      : ListView.builder(
                          itemCount: goals.length,
                          itemBuilder: (context, index) {
                            Map<String, dynamic> goal = goals[index];
                            bool done = goal['done'] == true;
                            // STATIC: one goal card
                            return Card(
                              child: ListTile(
                                leading: Checkbox(
                                  value: done,
                                  // CONNECTION: checkbox calls toggleDone
                                  onChanged: (value) => toggleDone(index),
                                ),
                                title: Text(
                                  goal['subject'],
                                  style: TextStyle(
                                    decoration: done
                                        ? TextDecoration.lineThrough
                                        : TextDecoration.none,
                                    color: done ? Colors.grey : null,
                                  ),
                                ),
                                subtitle: Text('${goal['hours']} hours'),
                                trailing: IconButton(
                                  icon: Icon(Icons.delete, color: Colors.red),
                                  // CONNECTION: delete calls deleteGoal
                                  onPressed: () => deleteGoal(index),
                                ),
                                // CONNECTION: tapping the tile also toggles done
                                onTap: () => toggleDone(index),
                              ),
                            );
                          },
                        ),
            ),
          ],
        ),
      ),
      // STATIC: FloatingActionButton opens the add goal screen
      floatingActionButton: FloatingActionButton(
        // CONNECTION: FAB calls openAddGoalScreen
        onPressed: openAddGoalScreen,
        tooltip: 'Add goal',
        child: Icon(Icons.add),
      ),
    );
  }
}

// STATIC: ONE reusable summary card used three times in the Row above
class StatCard extends StatelessWidget {
  final String label;
  final String value;

  const StatCard({super.key, required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    // STATIC: card layout with a big value and a small label
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: EdgeInsets.symmetric(vertical: 12, horizontal: 8),
        child: Column(
          children: [
            Text(
              value,
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
            ),
            SizedBox(height: 4),
            Text(
              label,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12, color: Colors.grey),
            ),
          ],
        ),
      ),
    );
  }
}

// STATE: second screen where the user types a new goal
class AddGoalScreen extends StatefulWidget {
  const AddGoalScreen({super.key});

  @override
  State<AddGoalScreen> createState() {
    return AddGoalScreenState();
  }
}

class AddGoalScreenState extends State<AddGoalScreen> {
  // LOGIC: controllers for the subject and hours text fields
  final TextEditingController subjectController = TextEditingController();
  final TextEditingController hoursController = TextEditingController();

  // LOGIC: error message shown when validation fails
  String errorMessage = '';

  // LOGIC: free the controllers when the screen closes
  @override
  void dispose() {
    subjectController.dispose();
    hoursController.dispose();
    super.dispose();
  }

  // LOGIC: validate the fields and return the new goal to the first screen
  void saveGoal() {
    String subject = subjectController.text.trim();
    int? hours = int.tryParse(hoursController.text.trim());

    if (subject.isEmpty) {
      setState(() {
        errorMessage = 'Please enter a subject.';
      });
      return;
    }
    if (hours == null || hours <= 0) {
      setState(() {
        errorMessage = 'Hours must be a number greater than 0.';
      });
      return;
    }

    // CONNECTION: send the new goal back to the first screen
    Navigator.pop(context, {
      'subject': subject,
      'hours': hours,
      'done': false,
    });
  }

  @override
  Widget build(BuildContext context) {
    // STATIC: form layout (Scaffold + AppBar + two TextFields + Save button)
    return Scaffold(
      appBar: AppBar(
        title: Text('Add Goal'),
      ),
      body: Padding(
        padding: EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // STATIC: subject input
            TextField(
              controller: subjectController,
              decoration: InputDecoration(labelText: 'Subject'),
            ),
            SizedBox(height: 12),
            // STATIC: hours input
            TextField(
              controller: hoursController,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(labelText: 'Hours'),
            ),
            SizedBox(height: 12),
            // CONNECTION: validation error reads the errorMessage state
            if (errorMessage.isNotEmpty)
              Padding(
                padding: EdgeInsets.only(bottom: 12),
                child: Text(
                  errorMessage,
                  style: TextStyle(color: Colors.red),
                ),
              ),
            // CONNECTION: Save button calls saveGoal
            ElevatedButton(
              onPressed: saveGoal,
              child: Text('Save'),
            ),
          ],
        ),
      ),
    );
  }
}
