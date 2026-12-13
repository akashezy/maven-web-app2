# Maven Web App CI/CD Pipeline

## Project Overview

This project automates the build and delivery of a Java web application using Jenkins on an AWS EC2 instance running Ubuntu 26.04. The pipeline builds a WAR with Maven, analyzes the source with SonarQube, publishes the WAR to Nexus, deploys it to Tomcat, and pushes a Docker image to Docker Hub.

| Project detail | Value |
|---|---|
| GitHub repository | `akashezy/maven-web-app2` |
| Branch | `main` |
| Maven coordinates | `org.scopeindia:01-maven-web-app:3.0-RELEASE` |
| WAR output | `target/maven-web-app.war` |
| Tomcat context | `/maven-web-app` |
| Docker Hub image | `akashezy/mavenwebapp:latest` |

## Tools and Ports

All services run on the same EC2 instance. Jenkins uses local addresses to connect to SonarQube, Nexus, and Tomcat.

| Tool | Project configuration |
|---|---|
| Jenkins | Port 8080 |
| Maven | 3.9.9, configured in Jenkins |
| SonarQube | `lts-community` image, port 9000 |
| Nexus Repository | 3.99.2 Community, port 8081 |
| Apache Tomcat | Tomcat 9, port 8082 |
| Docker | Builds and pushes the project image |
| Kubernetes | Not included in the final pipeline |

## Setup Steps

### 1. Prepare the EC2 Instance

Launch Ubuntu 26.04 on EC2 and allow SSH access. Add inbound access for Jenkins on port 8080. Add ports 9000, 8081, and 8082 only if you need to open SonarQube, Nexus, and the application in a browser. Restrict access to your IP where possible.

### 2. Install Jenkins, Java, and Docker

Install a Jenkins-supported Java version, Jenkins LTS, and Docker Engine using the Ubuntu package instructions. Give the Jenkins service account access to Docker so it can build and push images. Open Jenkins at `http://<EC2-PUBLIC-IP>:8080`.

### 3. Start SonarQube and Nexus

Run SonarQube and Nexus as Docker containers with persistent data volumes. SonarQube uses port 9000; Nexus uses port 8081. If a container with the required name already exists, start it instead of creating a duplicate.

### 4. Install and Configure Tomcat

Install Tomcat 9 as a standalone service under `/opt/tomcat9`. Use port 8082 because Jenkins uses port 8080. Create a Tomcat deployment account with the `manager-script` role. Jenkins deploys the WAR to the `/maven-web-app` context.

### 5. Configure SonarQube and Nexus

In Jenkins, register a SonarQube installation named `SonarQube`, using `http://localhost:9000` and a SonarQube token. In SonarQube, add a webhook to `http://<EC2-PRIVATE-IP>:8080/sonarqube-webhook/`; keep the trailing slash.

In Nexus, create a hosted Maven repository named `maven-releases`. This project allows redeployment because it reuses version `3.0-RELEASE`. For normal release management, publish a new version instead of overwriting an existing release.

### 6. Add Jenkins Tools, Plugins, and Credentials

Configure Maven 3.9.9 in **Manage Jenkins → Tools** with the exact name `maven-3.9.9`. Install the Git, Pipeline, Credentials Binding, SonarQube Scanner, and Deploy to container plugins if they are not already installed.

Add these credentials in Jenkins. Never put passwords or tokens in GitHub.

| Credential ID | Jenkins credential type | Purpose |
|---|---|---|
| `nexus-maven-settings` | Secret file | Maven settings with Nexus server ID `nexus` |
| `tomcat-manager` | Username and password | Tomcat deployment |
| `dockerhub-creds` | Username and password | Docker Hub login; use an access token as the password |
| SonarQube token | Secret text or SonarQube server credential | SonarQube analysis |

### 7. Create and Run the Jenkins Pipeline

The demonstrated pipeline was entered in Jenkins as an inline Pipeline script. The repository was not changed. To store the pipeline in GitHub, add a new file named `Jenkinsfile` at the repository root and configure Jenkins to use **Pipeline script from SCM**.

The Jenkins Stage View displays these nine stages in order:

1. Tool Install
2. clone repository
3. Maven Build
4. SonarQube Analysis
5. Quality Gate
6. Publish WAR to Nexus
7. Deploy WAR to Tomcat
8. Docker Build
9. Docker Push

The Tool Install stage is displayed by Jenkins for the configured Maven tool. Start the job from Jenkins; the shown successful run was user-started.

## Verify the Results

- **Jenkins:** Confirm all nine stages are green.
- **SonarQube:** Check the project analysis and Quality Gate.
- **Nexus:** Find the WAR and POM in `maven-releases` under `org.scopeindia:01-maven-web-app:3.0-RELEASE`.
- **Tomcat:** Open `http://<EC2-PUBLIC-IP>:8082/maven-web-app/`. The project returned HTTP 200.
- **Docker Hub:** Confirm the `latest` tag exists for `akashezy/mavenwebapp`.

## Scope and Security Notes

The WAR is deployed to standalone Tomcat. The Docker image is built and pushed but is not run by this pipeline. Kubernetes is not included.

Use the EC2 private IP for the SonarQube webhook and the current public IP for browser access. Do not commit credentials, `settings.xml`, private keys, or real EC2 addresses to the repository.
