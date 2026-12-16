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

                    trap 'docker rm -f "$container_id" >/dev/null' EXIT

                    attempt=1
                    until curl -fsS --max-time 2 http://127.0.0.1:8002/health >/dev/null
                    do
                        if [ "$attempt" -ge 10 ]; then
                            echo "FAIL: ShopEasy did not become ready after 10 attempts."
                            docker logs "$container_id" || true
                            exit 1
                        fi

                        echo "Waiting for ShopEasy (attempt $attempt of 10)..."
                        sleep 1
                        attempt=$((attempt + 1))
                    done

                    bash scripts/smoke-test.sh http://127.0.0.1:8002
                '''
            }
        }

        stage('Publish image') {
            steps {
                withCredentials([usernamePassword(
                    credentialsId: 'dockerhub-shopeasy',
                    usernameVariable: 'DOCKERHUB_USER',
                    passwordVariable: 'DOCKERHUB_TOKEN'
                )]) {
                    sh '''
                        set +x

                        DOCKER_CONFIG="$(mktemp -d)"
                        export DOCKER_CONFIG
                        trap 'rm -rf -- "$DOCKER_CONFIG"' EXIT

                        local_image="shopeasy:ci-$BUILD_NUMBER"
                        remote_image="docker.io/$DOCKERHUB_USER/shopeasy-cicd:ci-$BUILD_NUMBER"

                        printf '%s\\n' "$DOCKERHUB_TOKEN" |
                            docker login --username "$DOCKERHUB_USER" --password-stdin

                        docker tag "$local_image" "$remote_image"
                        docker push "$remote_image"
                    '''
                }
            }
        }
    }
}
