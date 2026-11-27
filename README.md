Trivia Showdown – In-Class Activity 15
Student: Greena Nisheethkumar Patel
Panther ID: 002986028
Overview
This Flutter app retrieves five easy general-knowledge multiple-choice
questions from the Open Trivia Database. Players receive immediate
feedback, complete a round, view their score, and simulate submitting it
to a leaderboard.
Setup and running
Requirements: Flutter SDK, Dart, an emulator or simulator, and internet
access.
git clone https://github.com/greena-19/trivia_showdown_activity15.git
cd trivia_showdown_activity15
flutter pub get
flutter run
To check the source code, run flutter analyze. The app was manually
evaluated on an iPhone simulator. Android internet permission is
included in the manifest.
Implementation
The app uses the http package to send a GET request to:

https://opentdb.com/api.php?amount=5&category=9&difficulty=easy&type=multiple

It checks HTTP status 200 and API response code 0 separately, validates
that five questions were returned, and maps JSON records to Question
objects. Common HTML entities are decoded, and answer choices are
shuffled. A loading indicator is shown while fetching; failures display
an error and Retry button. Each question accepts only one answer, with
green correct-answer feedback and red incorrect-answer feedback. Replay
resets the score and fetches another round.
Score submission
The final score action creates a payload containing score,
total_questions, timestamp, and mode. A two-second asynchronous
delay simulates submission. No POST request is sent and no remote data
is stored. The interface explicitly identifies this as a simulation.
Testing and evidence
Screenshots and terminal evidence are provided separately in the
inclass15 folder.
Test	Observed result	Status
API retrieval	HTTP 200, API code 0, five questions	Verified
Correct answer	Green feedback; score increased to 1	Verified
Incorrect answer	Red selection, green correct option; score stayed at 1	Verified
Progression	Advanced to question 2	Verified
Final result	2/5, 40% accuracy	Verified
Simulated sync	Confirmation displayed; no backend write	Verified
Payload	Score 2, total 5, simulation mode logged	Verified
Replay	New question, question 1/5, score 0	Verified
Network failure	Error message and Retry button displayed	Verified
Duplicate taps	Score remained 1 in screenshots; repeated taps not independently confirmed	Partial evidence
Loading and retry recovery	Implemented; no confirmed screenshots	Not verified


Graduate critical thinking
Restart and offline experience
I would save the last complete question set, shuffled answer order,
current question index, selected answers, score, and retrieval timestamp
locally. A small JSON snapshot in local storage would be sufficient for
this app. Saving the entire round together would reduce inconsistencies
between the score and answer state. On restart, I would validate the
snapshot and offer to resume a valid round. Cached questions would be
labeled with their retrieval time and an offline indicator. If the cache
is incomplete or corrupted, the app would discard it and offer a fresh
request rather than silently presenting invalid data. Older complete
rounds could be offered as offline practice with a stale-data warning.
Compared with fetching on every restart, this design improves continuity
but requires cache validation and expiration rules. I would test by
closing the app midway through a round, disabling connectivity, and
checking that the restored score and question position match the saved
state.
Local score history versus a shared leaderboard
I would store completed rounds locally with score, question count,
timestamp, and submission status. The screen would be labeled “Local
Score History – This Device Only,” rather than “Leaderboard.” Simulated
submissions would never be marked as remotely synchronized. A local JSON
list is sufficient for a small history; SQLite would be more useful if
the app later needed filtering or larger datasets. Local storage
supports offline access but cannot establish shared rankings across
devices. I would test by completing a round on one device and opening
the app on another device. The second device should not show the first
device’s score as a shared result.

These persistence features are proposed designs, not implemented
features.
API bridge and limitations
A successful HTTP response does not guarantee usable API data, so the
app also validates the API-level response and result count. A real
leaderboard would require an instructor-approved endpoint, a POST
request with a JSON payload, and confirmation from the server before
displaying remote success. The current app requires internet access for
new questions and does not persist rounds or score history. Network
errors currently include technical exception details; a shorter
user-facing message would improve usability.