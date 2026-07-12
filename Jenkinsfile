pipeline {
    agent any

    environment {
        REPO_URL = 'https://github.com/dattaprasads-24/Project_5.git'
        BRANCH   = 'main'

        JENKINS_SERVER_IP = '10.0.1.79' 
    }

    stages {
        stage('1. Checkout Code') {
            steps {
                echo 'Fetching fresh application code...'
                git branch: "${env.BRANCH}", url: "${env.REPO_URL}"
            }
        }

        stage('2. Build Docker Images') {
            steps {
                echo 'Building Docker images...'
                sh 'docker build --no-cache -t frontend-app:latest ./frontend'
                sh 'docker build --no-cache -t backend-api:latest ./backend'
            }
        }

        stage('3. Clean & Deploy Infrastructure') {
            steps {
                echo 'Stopping and cleaning legacy containers...'
                sh '''
                    docker stop frontend-container backend-container db-container 2>/dev/null || true
                    docker rm -f frontend-container backend-container db-container 2>/dev/null || true
                '''

                echo 'Deploying Database Container...'
                sh '''
                    docker run -d \
                      --name db-container \
                      -p 3306:3306 \
                      -e MYSQL_ROOT_PASSWORD=your_secure_password \
                      -e MYSQL_DATABASE=employee_db \
                      -e MYSQL_ROOT_HOST='%' \
                      mysql:latest
                '''

                echo 'Waiting for database to initialize...'
                sh 'sleep 15' 

                echo 'Deploying Backend Container...'
                sh """
                    docker run -d \
                      --name backend-container \
                      -p 5000:5000 \
                      -e DB_HOST=${env.JENKINS_SERVER_IP} \
                      -e DB_USER=root \
                      -e DB_PASSWORD=your_secure_password \
                      -e DB_NAME=employee_db \
                      backend-api:latest
                """

                echo 'Deploying Frontend Container...'
            
                sh '''
                    docker run -d \
                      --name frontend-container \
                      -p 80:80 \
                      frontend-app:latest
                '''
            }
        }
    }
}
