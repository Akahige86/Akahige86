package main

import (
	"context"
	"fmt"
	"math/rand"
	"time"
)

// App struct
type App struct {
	ctx            context.Context
	currentQuiz    []Question
	currentIndex   int
	score          int
	totalQuestions int
}

// Question represents a quiz question
type Question struct {
	Question string   `json:"question"`
	Options  []string `json:"options"`
	Answer   int      `json:"answer"`
}

// QuizResult represents the result of the quiz
type QuizResult struct {
	Score          int     `json:"score"`
	TotalQuestions int     `json:"totalQuestions"`
	Percentage     float64 `json:"percentage"`
	Message        string  `json:"message"`
}

// NewApp creates a new App application struct
func NewApp() *App {
	return &App{}
}

// startup is called when the app starts. The context is saved
// so we can call the runtime methods
func (a *App) startup(ctx context.Context) {
	a.ctx = ctx
	rand.Seed(time.Now().UnixNano())
}

// GetQuestions returns a set of quiz questions
func (a *App) GetQuestions() []Question {
	questions := []Question{
		{
			Question: "What is the capital of France?",
			Options:  []string{"London", "Berlin", "Paris", "Madrid"},
			Answer:   2,
		},
		{
			Question: "Which programming language is known for its simplicity and is used for backend development?",
			Options:  []string{"Python", "JavaScript", "C++", "Go"},
			Answer:   3,
		},
		{
			Question: "What does HTML stand for?",
			Options:  []string{"Hypertext Markup Language", "High Tech Modern Language", "Home Tool Markup Language", "Hyperlinks and Text Markup Language"},
			Answer:   0,
		},
		{
			Question: "What is 2 + 2?",
			Options:  []string{"3", "4", "5", "6"},
			Answer:   1,
		},
		{
			Question: "Which planet is known as the Red Planet?",
			Options:  []string{"Venus", "Mars", "Jupiter", "Saturn"},
			Answer:   1,
		},
		{
			Question: "Who wrote 'Romeo and Juliet'?",
			Options:  []string{"Charles Dickens", "William Shakespeare", "Jane Austen", "Mark Twain"},
			Answer:   1,
		},
		{
			Question: "What is the largest ocean on Earth?",
			Options:  []string{"Atlantic Ocean", "Indian Ocean", "Arctic Ocean", "Pacific Ocean"},
			Answer:   3,
		},
		{
			Question: "In what year did World War II end?",
			Options:  []string{"1943", "1944", "1945", "1946"},
			Answer:   2,
		},
		{
			Question: "What is the smallest prime number?",
			Options:  []string{"0", "1", "2", "3"},
			Answer:   2,
		},
		{
			Question: "Which element has the chemical symbol 'O'?",
			Options:  []string{"Gold", "Oxygen", "Osmium", "Oganesson"},
			Answer:   1,
		},
	}

	// Shuffle questions
	rand.Shuffle(len(questions), func(i, j int) {
		questions[i], questions[j] = questions[j], questions[i]
	})

	a.currentQuiz = questions
	a.currentIndex = 0
	a.score = 0
	a.totalQuestions = len(questions)

	return questions
}

// CheckAnswer checks if the answer is correct
func (a *App) CheckAnswer(questionIndex int, answerIndex int) bool {
	if questionIndex >= 0 && questionIndex < len(a.currentQuiz) {
		if a.currentQuiz[questionIndex].Answer == answerIndex {
			a.score++
			return true
		}
	}
	return false
}

// GetResult returns the quiz result
func (a *App) GetResult() QuizResult {
	percentage := float64(a.score) / float64(a.totalQuestions) * 100
	var message string

	switch {
	case percentage == 100:
		message = "Perfect! You got all answers correct!"
	case percentage >= 80:
		message = "Excellent! You did great!"
	case percentage >= 60:
		message = "Good job! You passed!"
	case percentage >= 40:
		message = "Not bad, but you can do better!"
	default:
		message = "Keep practicing! You'll improve!"
	}

	return QuizResult{
		Score:          a.score,
		TotalQuestions: a.totalQuestions,
		Percentage:     percentage,
		Message:        message,
	}
}

// ResetQuiz resets the quiz
func (a *App) ResetQuiz() {
	a.currentQuiz = nil
	a.currentIndex = 0
	a.score = 0
	a.totalQuestions = 0
}

// Greet returns a greeting for the given name
func (a *App) Greet(name string) string {
	return fmt.Sprintf("Hello %s, Welcome to Quiz App!", name)
}
