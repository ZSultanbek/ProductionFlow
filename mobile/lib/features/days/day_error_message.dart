import 'package:productionflow/core/api/api_exception.dart';
import 'package:productionflow/core/widgets/error_view.dart';

/// What to tell the person when planning or deleting a day fails. The two
/// refusals the API has for days get their own words; the rest read as they
/// do everywhere.
String dayErrorMessage(ApiException error) => switch (error) {
  ClientErrorException(code: 'day_not_empty') =>
    'This day still has scenes or people. Move them off it first.',
  ClientErrorException(code: 'no_change') =>
    'Nothing would change: the day is already there.',
  ClientErrorException(code: 'forbidden') =>
    'Only a producer can change the schedule.',
  _ => ErrorView.messageFor(error),
};
