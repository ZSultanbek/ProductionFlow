import 'package:flutter/material.dart';
import 'package:productionflow/features/days/person_ref.dart';

/// The people on set for the whole day, or a line saying there are none.
class PeopleSection extends StatelessWidget {
  const PeopleSection({super.key, required this.people});

  final List<PersonRef> people;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
        child: Text(
          'On set all day',
          style: Theme.of(context).textTheme.titleMedium,
        ),
      ),
      if (people.isEmpty)
        const ListTile(title: Text('Nobody is on set for the whole day.')),
      for (final person in people)
        ListTile(
          leading: const Icon(Icons.person_outline),
          title: Text(person.displayName),
          subtitle: Text(person.role),
        ),
    ],
  );
}
