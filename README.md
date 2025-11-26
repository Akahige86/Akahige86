# Quiz Application

A simple and interactive quiz application built with Go and Wails that runs on both web and desktop platforms.

## Features

- 10 diverse quiz questions covering various topics
- Beautiful, modern UI with smooth animations
- Real-time answer feedback
- Score calculation with performance messages
- Randomized question order for variety
- Cross-platform desktop application

## Prerequisites

Before running this application, make sure you have the following installed:

- [Go](https://golang.org/dl/) (version 1.21 or higher)
- [Wails](https://wails.io/) (version 2.8.0 or higher)
- Node.js and npm (for Wails development mode)

### Installing Wails

```bash
go install github.com/wailsapp/wails/v2/cmd/wails@latest
```

## Installation

1. Clone the repository:
```bash
git clone <repository-url>
cd Akahige86
```

2. Install dependencies:
```bash
go mod download
```

## Running the Application

### Development Mode

To run the application in development mode with hot reload:

```bash
wails dev
```

This will start the application with live reloading, making it easy to develop and see changes in real-time.

### Building for Production

To build the application for your current platform:

```bash
wails build
```

The compiled binary will be available in the `build/bin/` directory.

### Building for Specific Platforms

**Windows:**
```bash
wails build -platform windows/amd64
```

**macOS:**
```bash
wails build -platform darwin/amd64
```

**Linux:**
```bash
wails build -platform linux/amd64
```

## Project Structure

```
.
├── main.go              # Application entry point
├── app.go               # Application logic and quiz functionality
├── go.mod               # Go module dependencies
├── wails.json           # Wails configuration
├── frontend/            # Frontend files
│   ├── index.html      # Main HTML file
│   ├── styles.css      # Styling
│   └── app.js          # JavaScript application logic
└── README.md           # This file
```

## How to Play

1. Launch the application
2. Click "Start Quiz" on the welcome screen
3. Read each question carefully
4. Click on your chosen answer
5. The app will show if your answer is correct (green) or incorrect (red)
6. Click "Next Question" to proceed
7. View your final score and performance message
8. Click "Try Again" to restart the quiz

## Quiz Features

- **10 Questions**: Covering topics like geography, programming, history, and science
- **Multiple Choice**: Each question has 4 options
- **Instant Feedback**: See if your answer is correct immediately
- **Progress Tracking**: Visual progress bar shows your position in the quiz
- **Performance Scoring**: Get a personalized message based on your score
  - 100%: Perfect score message
  - 80-99%: Excellent performance
  - 60-79%: Good job
  - 40-59%: Room for improvement
  - Below 40%: Keep practicing

## Customization

### Adding More Questions

Edit the `GetQuestions()` function in `app.go` to add more questions:

```go
{
    Question: "Your question here?",
    Options:  []string{"Option 1", "Option 2", "Option 3", "Option 4"},
    Answer:   0, // Index of correct answer (0-3)
},
```

### Changing the UI

Modify `frontend/styles.css` to customize colors, fonts, and layout.

### Modifying Logic

Update `frontend/app.js` for frontend behavior changes or `app.go` for backend logic modifications.

## Technologies Used

- **Go**: Backend logic and application structure
- **Wails v2**: Framework for building desktop applications
- **HTML/CSS/JavaScript**: Frontend interface
- **Embedded File System**: All frontend assets are embedded in the binary

## License

This project is open source and available for educational purposes.

## Contributing

Feel free to submit issues or pull requests to improve the quiz application!
