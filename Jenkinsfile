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
                    container_id=$(docker run -d -p 127.0.0.1:8002:8000 "shopeasy:ci-$BUILD_NUMBER")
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

        stage('Deploy to EC2') {
            environment {
                EC2_HOST = '16.178.175.79'
            }

            steps {
                withCredentials([
                    sshUserPrivateKey(
                        credentialsId: 'shopeasy-ec2-ssh',
                        keyFileVariable: 'EC2_KEY',
                        usernameVariable: 'EC2_USER'
                    ),
                    file(
                        credentialsId: 'shopeasy-ec2-known-hosts',
                        variable: 'EC2_KNOWN_HOSTS'
                    )
                ]) {
                    sh '''
                        set -eu

                        ec2_ssh() {
                            ssh -i "$EC2_KEY" \
                                -o BatchMode=yes \
                                -o ConnectTimeout=10 \
                                -o StrictHostKeyChecking=yes \
                                -o UserKnownHostsFile="$EC2_KNOWN_HOSTS" \
                                "$EC2_USER@$EC2_HOST" "$@"
                        }

                        image="docker.io/akashadsul22/shopeasy-cicd:ci-$BUILD_NUMBER"

                        ec2_ssh "bash -s -- '$image'" <<'REMOTE'
set -eu
image="$1"

sudo -n docker pull "$image"

if sudo -n docker container inspect shopeasy-app >/dev/null 2>&1; then
    sudo -n docker stop shopeasy-app
    sudo -n docker rm shopeasy-app
fi

sudo -n docker run -d --name shopeasy-app -p 127.0.0.1:8000:8000 "$image"

for attempt in $(seq 1 10); do
    if curl -fsS --max-time 2 http://127.0.0.1:8000/health >/dev/null; then
        exit 0
    fi
    sleep 1
done

sudo -n docker logs shopeasy-app || true
exit 1
REMOTE

                        ec2_ssh 'bash -s -- http://127.0.0.1:8000' \
                            < scripts/smoke-test.sh
                    '''
                }
            }
        }
    }
}
