# LFCS Exam Preparation Quiz

An interactive quiz application built with Go and Wails to help you prepare for the Linux Foundation Certified System Administrator (LFCS) exam. Runs on both web and desktop platforms.

## Features

- 20 LFCS-focused questions covering essential Linux system administration topics
- Topics include: file permissions, process management, user management, networking, storage, systemd, cron, and more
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

## How to Use

1. Launch the application
2. Click "Start Quiz" on the welcome screen
3. Read each LFCS-related question carefully
4. Click on your chosen answer
5. The app will show if your answer is correct (green) or incorrect (red)
6. Click "Next Question" to proceed
7. View your final score and performance message
8. Click "Try Again" to practice more

## LFCS Topics Covered

- **Essential Commands**: chmod, grep, find, tar, file permissions
- **User & Group Management**: useradd, usermod, /etc/passwd
- **Process Management**: ps, kill, signals
- **System Services**: systemd, systemctl
- **Storage & Filesystems**: LVM, /etc/fstab, du, df
- **Networking**: ifconfig, network configuration
- **Logging**: /var/log directory structure
- **Task Scheduling**: cron daemon and crontab
- **I/O Redirection**: stdout, stderr redirection

## Quiz Features

- **20 Questions**: Covering core LFCS exam domains
- **Multiple Choice**: Each question has 4 options
- **Instant Feedback**: See if your answer is correct immediately
- **Progress Tracking**: Visual progress bar shows your position in the quiz
- **Performance Scoring**: Get a personalized message based on your score
  - 100%: Perfect score - LFCS ready!
  - 80-99%: Excellent performance
  - 60-79%: Good job
  - 40-59%: Room for improvement
  - Below 40%: Keep practicing

## Customization

### Adding More LFCS Questions

Edit the `GetQuestions()` function in `app.go` to add more questions:

```go
{
    Question: "Which command creates a logical volume?",
    Options:  []string{"lvcreate", "vgcreate", "pvcreate", "lvmcreate"},
    Answer:   0, // Index of correct answer (0-3)
},
```

Focus on LFCS exam domains:
- Essential Commands (25%)
- Operation of Running Systems (20%)
- User and Group Management (10%)
- Networking (12%)
- Service Configuration (20%)
- Storage Management (13%)

### Changing the UI

Modify `frontend/styles.css` to customize colors, fonts, and layout.

### Modifying Logic

Update `frontend/app.js` for frontend behavior changes or `app.go` for backend logic modifications.

## Technologies Used

- **Go**: Backend logic and application structure
- **Wails v2**: Framework for building desktop applications
- **HTML/CSS/JavaScript**: Frontend interface
- **Embedded File System**: All frontend assets are embedded in the binary

## About LFCS

The Linux Foundation Certified System Administrator (LFCS) exam is a performance-based certification that validates your ability to perform essential system administration tasks on Linux systems. This quiz app helps you prepare by testing your knowledge of key concepts.

## License

This project is open source and available for educational purposes.

## Contributing

Feel free to submit issues or pull requests to add more LFCS questions and improve the quiz application!
