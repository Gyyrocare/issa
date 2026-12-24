let stories = try Book.load(URL(fileURLWithPath: "App/Atelier/books.json"))
var readings = stories.prefix(2).map { book in
    ReadLog(bookID: book.id, words: book.words, seconds: 60, answers: book.quiz.map { $0.choices[0] })
}
precondition(ReadLog.suggested(readings, books: stories, initial: 1) == 2)
readings[0].assisted = [1]
precondition(ReadLog.suggested(readings, books: stories, initial: 1) == 1)
readings[0].mistakes = 2
precondition(readings[0].speed == stories[0].words - 2)
let decoded = try JSONDecoder().decode([ReadLog].self, from: JSONEncoder().encode(readings))
precondition(decoded[0].score(stories[0]) == 4)
print("Lecture, précision, adaptation et stockage OK")
