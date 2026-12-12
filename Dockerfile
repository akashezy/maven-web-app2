FROM tomcat:latest
MAINTAINER akashezy <devanakash06@Ggmail.com>
EXPOSE 8080
COPY target/maven-web-app.war /usr/local/tomcat/webapps/maven-web-app.war
