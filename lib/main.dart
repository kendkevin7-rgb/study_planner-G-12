import 'package:material_ui/material_ui.dart';

void main() {
  runApp(MyApp());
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
  // LOGIC: all goals live here. Each goal is a Map with subject, hours, done.
  List<Map<String, dynamic>> goals = [
    {'subject': 'Mathematics', 'hours': 2, 'done': false},
    {'subject': 'Physics', 'hours': 1, 'done': false},
    {'subject': 'Programming', 'hours': 3, 'done': true},
  ];

  // LOGIC: subjects used when the FAB adds a sample goal
  List<String> sampleSubjects = ['English', 'Biology', 'History', 'Chemistry'];

  // LOGIC: add a sample goal, then rebuild the UI
  void addSampleGoal() {
    setState(() {
      String subject = sampleSubjects[goals.length % sampleSubjects.length];
      goals.add({'subject': subject, 'hours': 1, 'done': false});
    });
  }

  // LOGIC: mark one goal as done (or not done)
  void toggleDone(int index) {
    setState(() {
      goals[index]['done'] = !goals[index]['done'];
    });
  }

  // LOGIC: delete one goal
  void deleteGoal(int index) {
    setState(() {
      goals.removeAt(index);
    });
  }

  @override
  Widget build(BuildContext context) {
    // STATIC: page layout (Scaffold + AppBar + heading + list + FAB)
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
            // CONNECTION: ListView.builder renders the goals data
            Expanded(
              child: goals.isEmpty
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
                              // CONNECTION: tapping the checkbox calls toggleDone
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
                              // CONNECTION: tapping delete calls deleteGoal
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
      // STATIC: FloatingActionButton that adds a sample goal
      floatingActionButton: FloatingActionButton(
        // CONNECTION: FAB calls the addSampleGoal logic
        onPressed: addSampleGoal,
        tooltip: 'Add sample goal',
        child: Icon(Icons.add),
      ),
    );
  }
}
