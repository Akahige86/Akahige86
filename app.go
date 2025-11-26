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

// GetQuestions returns a set of LFCS exam preparation questions
func (a *App) GetQuestions() []Question {
	questions := []Question{
		{
			Question: "Which command is used to change file permissions in Linux?",
			Options:  []string{"chown", "chmod", "chgrp", "chperm"},
			Answer:   1,
		},
		{
			Question: "What is the default permission for a newly created directory (with umask 0022)?",
			Options:  []string{"755", "644", "777", "666"},
			Answer:   0,
		},
		{
			Question: "Which command displays currently running processes?",
			Options:  []string{"ls", "ps", "top", "proc"},
			Answer:   1,
		},
		{
			Question: "What does the 'systemctl enable servicename' command do?",
			Options:  []string{"Start the service immediately", "Configure the service to start at boot", "Stop the service", "Restart the service"},
			Answer:   1,
		},
		{
			Question: "Which file contains user account information in Linux?",
			Options:  []string{"/etc/shadow", "/etc/passwd", "/etc/group", "/etc/users"},
			Answer:   1,
		},
		{
			Question: "What command would you use to create a compressed tar archive?",
			Options:  []string{"tar -xzf", "tar -czf", "tar -tvf", "gzip -c"},
			Answer:   1,
		},
		{
			Question: "Which command displays the disk usage of directories and files?",
			Options:  []string{"df", "du", "fdisk", "lsblk"},
			Answer:   1,
		},
		{
			Question: "What is the purpose of the /etc/fstab file?",
			Options:  []string{"Store user passwords", "Configure network interfaces", "Define filesystems to mount at boot", "List installed packages"},
			Answer:   2,
		},
		{
			Question: "Which command is used to add a new user in Linux?",
			Options:  []string{"adduser", "useradd", "newuser", "Both A and B"},
			Answer:   3,
		},
		{
			Question: "What does the 'grep -r' command do?",
			Options:  []string{"Remove files", "Search recursively through directories", "Reverse the search pattern", "Read from a file"},
			Answer:   1,
		},
		{
			Question: "Which directory contains system log files?",
			Options:  []string{"/var/log", "/etc/log", "/usr/log", "/home/log"},
			Answer:   0,
		},
		{
			Question: "What command shows network interface configuration?",
			Options:  []string{"netstat", "ifconfig", "ipconfig", "netconf"},
			Answer:   1,
		},
		{
			Question: "Which signal does 'kill -9' send to a process?",
			Options:  []string{"SIGTERM", "SIGKILL", "SIGHUP", "SIGSTOP"},
			Answer:   1,
		},
		{
			Question: "What does LVM stand for?",
			Options:  []string{"Linux Virtual Machine", "Logical Volume Manager", "Local Volume Mount", "Linux Volume Manager"},
			Answer:   1,
		},
		{
			Question: "Which command is used to modify an existing user account?",
			Options:  []string{"usermod", "moduser", "edituser", "chuser"},
			Answer:   0,
		},
		{
			Question: "What is the purpose of the cron daemon?",
			Options:  []string{"System logging", "Process management", "Task scheduling", "Network monitoring"},
			Answer:   2,
		},
		{
			Question: "Which file would you edit to configure scheduled tasks for the root user?",
			Options:  []string{"/etc/crontab", "/var/spool/cron/root", "Both A and B", "~/.crontab"},
			Answer:   2,
		},
		{
			Question: "What does the 'find / -name \"*.log\"' command do?",
			Options:  []string{"Delete all .log files", "Search for all .log files starting from root", "List logs in /var/log", "Create a .log file"},
			Answer:   1,
		},
		{
			Question: "Which command displays the last lines of a file and continues to show new lines as they are added?",
			Options:  []string{"tail", "tail -f", "head", "cat -f"},
			Answer:   1,
		},
		{
			Question: "What is the correct syntax to redirect both stdout and stderr to a file?",
			Options:  []string{"command > file 2>&1", "command >> file", "command 2> file", "command &> file only"},
			Answer:   0,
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
	return fmt.Sprintf("Hello %s, Welcome to LFCS Exam Prep!", name)
}
