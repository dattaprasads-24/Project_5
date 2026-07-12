pipeline {
    agent any

    environment {
        REPO_URL = 'https://github.com/dattaprasads-24/Project_5.git'
        BRANCH   = 'main'
        
        // insert private IP
        DB_PRIVATE_IP      = '10.0.3.9'
        BACKEND_PRIVATE_IP = '10.0.2.38'
    }

    stages {
        stage('1. Checkout Code') {
            steps {
                echo 'Fetching fresh application code...'
                git branch: "${ENVIRONMENT.BRANCH}", url: "${ENVIRONMENT.REPO_URL}"
            }
        }

        stage('2. Build Docker Images') {
            steps {
                echo 'Building Docker images...'
                sh 'docker build -t frontend-app:latest ./frontend'
                sh 'docker build -t backend-api:latest ./backend'
            }
        }

        stage('3. Clean Legacy Containers') {
            steps {
                echo 'Cleaning legacy containers to avoid port blocking...'
                sh '''
                    docker stop frontend-container backend-container 2>/dev/null || true
                    docker rm frontend-container backend-container 2>/dev/null || true
                '''
            }
        }

        stage('4. Deploy Multi-Tier Portal') {
            steps {
                echo 'Deploying application services...'
                sh """
                    docker run -d \\
                      --name backend-container \\
                      -p 5000:5000 \\
                      -e DB_HOST=${DB_PRIVATE_IP} \\
                      --restart always \\
                      backend-api:latest
                """
                
                sh '''
                    docker run -d \\
                      --name frontend-container \\
                      -p 80:80 \\
                      --restart always \\
                      frontend-app:latest
                '''
            }
        }
    }

    post {
        success {
            echo 'Deployment Phase completed successfully!'
        }
        failure {
            echo 'Deployment script failed. Check individual stage console logs.'
        }
    }
}
