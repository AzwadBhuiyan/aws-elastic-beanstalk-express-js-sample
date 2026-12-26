pipeline {
    agent any

    options {
        skipDefaultCheckout() // the first stage does it
        timeout(time: 15, unit: 'MINUTES')
    }

    parameters {
        booleanParam(name: 'PUBLISH', defaultValue: true, description: 'Push the image to Docker Hub when every check has passed')
    }

    environment {
        IMAGE = 'azwadhq/isec6000-node-app'
    }

    // The npm stages run in throwaway containers, as the normal user "node" and not as root.
    // A stage that fails stops the pipeline, so nothing after it runs.
    stages {
        stage('Checkout') {
            steps {
                checkout scm
            }
        }

        stage('Install packages') {
            steps {
                // "npm ci" installs exactly what the lock file says, or fails
                sh 'docker run --rm -u node -v "$PWD":/app -w /app node:24-alpine npm ci'
            }
        }

        stage('Unit tests') {
            steps {
                sh 'docker run --rm -u node -v "$PWD":/app -w /app node:24-alpine npm test'
            }
        }

        stage('Dependency vulnerability scan') {
            steps {
                // Known high and critical vulnerabilities stop the build
                sh 'docker run --rm -u node -v "$PWD":/app -w /app node:24-alpine npm audit --audit-level=high'
            }
        }

        stage('Build image') {
            steps {
                script {
                    image = docker.build("${IMAGE}:${BUILD_NUMBER}")
                }
            }
        }

        stage('Push to Docker Hub') {
            when {
                expression { params.PUBLISH }
            }
            steps {
                script {
                    docker.withRegistry('', 'docker-hub-credentials') {
                        image.push()
                        image.push('latest')
                    }
                }
            }
        }
    }

    post {
        always {
            cleanWs()
        }
    }
}
