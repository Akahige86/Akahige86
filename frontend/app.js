let questions = [];
let currentQuestionIndex = 0;
let selectedAnswer = null;

// Initialize app on load
window.onload = function() {
    loadGreeting();
}

// Load greeting message
async function loadGreeting() {
    try {
        const greeting = await window.go.main.App.Greet("User");
        document.getElementById('greeting').textContent = greeting;
    } catch (err) {
        console.error("Error loading greeting:", err);
    }
}

// Start the quiz
async function startQuiz() {
    try {
        questions = await window.go.main.App.GetQuestions();
        currentQuestionIndex = 0;
        showScreen('quiz-screen');
        loadQuestion();
    } catch (err) {
        console.error("Error starting quiz:", err);
    }
}

// Show specific screen
function showScreen(screenId) {
    document.querySelectorAll('.screen').forEach(screen => {
        screen.classList.remove('active');
    });
    document.getElementById(screenId).classList.add('active');
}

// Load current question
function loadQuestion() {
    if (currentQuestionIndex >= questions.length) {
        showResults();
        return;
    }

    const question = questions[currentQuestionIndex];
    selectedAnswer = null;

    // Update progress
    const progress = ((currentQuestionIndex + 1) / questions.length) * 100;
    document.getElementById('progress').style.width = progress + '%';
    document.getElementById('current-question').textContent = currentQuestionIndex + 1;
    document.getElementById('total-questions').textContent = questions.length;

    // Update question text
    document.getElementById('question-text').textContent = question.question;

    // Create options
    const optionsContainer = document.getElementById('options-container');
    optionsContainer.innerHTML = '';

    question.options.forEach((option, index) => {
        const optionDiv = document.createElement('div');
        optionDiv.className = 'option';
        optionDiv.textContent = option;
        optionDiv.onclick = () => selectAnswer(index);
        optionsContainer.appendChild(optionDiv);
    });

    // Hide next button
    document.getElementById('next-btn').style.display = 'none';
}

// Handle answer selection
async function selectAnswer(answerIndex) {
    if (selectedAnswer !== null) return; // Already answered

    selectedAnswer = answerIndex;
    const options = document.querySelectorAll('.option');

    // Disable all options
    options.forEach(option => option.classList.add('disabled'));

    // Check answer with backend
    try {
        const isCorrect = await window.go.main.App.CheckAnswer(currentQuestionIndex, answerIndex);
        const correctAnswer = questions[currentQuestionIndex].answer;

        // Show correct/incorrect feedback
        options[answerIndex].classList.add(isCorrect ? 'correct' : 'incorrect');

        // Always show the correct answer if user was wrong
        if (!isCorrect) {
            options[correctAnswer].classList.add('correct');
        }

        // Show next button
        document.getElementById('next-btn').style.display = 'block';
    } catch (err) {
        console.error("Error checking answer:", err);
    }
}

// Move to next question
function nextQuestion() {
    currentQuestionIndex++;
    loadQuestion();
}

// Show results
async function showResults() {
    try {
        const result = await window.go.main.App.GetResult();

        document.getElementById('score-percentage').textContent = Math.round(result.percentage);
        document.getElementById('result-message').textContent = result.message;
        document.getElementById('correct-answers').textContent = result.score;
        document.getElementById('total-answers').textContent = result.totalQuestions;

        showScreen('results-screen');
    } catch (err) {
        console.error("Error getting results:", err);
    }
}

// Restart quiz
async function restartQuiz() {
    try {
        await window.go.main.App.ResetQuiz();
        showScreen('welcome-screen');
        loadGreeting();
    } catch (err) {
        console.error("Error restarting quiz:", err);
    }
}
