pipeline {
    agent any

    options {
        disableConcurrentBuilds()
    }

    stages {
        stage('Verify Docker access') {
            steps {
                sh '''
                    whoami
                    docker version
                '''
            }
        }

        stage('Build image') {
            steps {
                sh 'docker build -t "shopeasy:ci-$BUILD_NUMBER" .'
            }
        }

        stage('Smoke test') {
            steps {
                sh '''
                    container_id=$(docker run -d \
                        -p 127.0.0.1:8002:8000 \
                        "shopeasy:ci-$BUILD_NUMBER")

                    trap 'docker stop "$container_id" >/dev/null; docker rm "$container_id" >/dev/null' EXIT

                    curl -fsS --retry 5 --retry-connrefused \
                        --max-time 2 http://127.0.0.1:8002/health >/dev/null

                    bash scripts/smoke-test.sh http://127.0.0.1:8002
                '''
            }
        }
    }
}
