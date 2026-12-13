pipeline {
    agent any

    tools {
        maven 'maven-3.9.9'
    }

    environment {
        DOCKER_IMAGE = 'akashezy/mavenwebapp'
        NEXUS_URL = 'http://127.0.0.1:8081/repository/maven-releases/'
        TOMCAT_URL = 'http://localhost:8082'
    }

    stages {
        stage('clone repository') {
            steps {
                git branch: 'main',
                    url: 'https://github.com/akashezy/maven-web-app2.git'
            }
        }

        stage('Maven Build') {
            steps {
                sh 'mvn clean package'
            }
        }

        stage('SonarQube Analysis') {
            steps {
                withSonarQubeEnv('SonarQube') {
                    sh 'mvn org.sonarsource.scanner.maven:sonar-maven-plugin:sonar'
                }
            }
        }

        stage('Quality Gate') {
            steps {
                timeout(time: 10, unit: 'MINUTES') {
                    waitForQualityGate abortPipeline: true
                }
            }
        }

        stage('Publish WAR to Nexus') {
            steps {
                withCredentials([
                    file(
                        credentialsId: 'nexus-maven-settings',
                        variable: 'MAVEN_SETTINGS'
                    )
                ]) {
                    sh '''
                        mvn -s "$MAVEN_SETTINGS" deploy:deploy-file \
                          -Dfile=target/maven-web-app.war \
                          -DpomFile=pom.xml \
                          -Dpackaging=war \
                          -DrepositoryId=nexus \
                          -Durl="$NEXUS_URL"
                    '''
                }
            }
        }

        stage('Deploy WAR to Tomcat') {
            steps {
                deploy adapters: [
                    tomcat9(
                        credentialsId: 'tomcat-manager',
                        path: '/manager/text',
                        url: env.TOMCAT_URL
                    )
                ],
                contextPath: '/maven-web-app',
                war: 'target/maven-web-app.war'
            }
        }

        stage('Docker Build') {
            steps {
                sh 'docker build -t "$DOCKER_IMAGE" .'
            }
        }

        stage('Docker Push') {
            steps {
                withCredentials([
                    usernamePassword(
                        credentialsId: 'dockerhub-creds',
                        usernameVariable: 'DOCKERHUB_USER',
                        passwordVariable: 'DOCKERHUB_TOKEN'
                    )
                ]) {
                    sh '''
                        set +x
                        trap 'docker logout >/dev/null 2>&1 || true' EXIT
                        printf '%s' "$DOCKERHUB_TOKEN" |
                          docker login --username "$DOCKERHUB_USER" --password-stdin
                        docker push "$DOCKER_IMAGE"
                    '''
                }
            }
        }
    }
}
