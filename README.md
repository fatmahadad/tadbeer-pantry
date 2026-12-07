# Tadbeer — تدبير

A pantry list that watches expiry dates and puts whatever is about to go off at the top.

## What it does

- Add what is in the kitchen with how many you have and the date it goes off.
- Every item gets a state from today's date: expired, today, the next three days, this week, or later, and the card says how many days are left or how many days ago it went off.
- The list is ordered by what to deal with first: the ones already gone, then today's, then the nearest dates.
- "استخدمت" takes one off the count and drops the item when the last one is used. There is a delete on every card too.
- The list is saved on the device with `shared_preferences`, so it is still there next time.

## Built with

Flutter and Dart. The rules live in `lib/logic/pantry.dart` so they can be tested without the UI: days left, the urgency buckets, the ordering, the counts, what expires within a number of days, and using items down to nothing.

```
lib/main.dart                  the app and the right-to-left wrapper
lib/logic/pantry.dart          items, expiry, urgency, ordering
lib/screens/home_screen.dart   the list and the add-item dialog
test/pantry_test.dart          tests for the rules
```

## Running it

```
flutter test
flutter run -d chrome
```
