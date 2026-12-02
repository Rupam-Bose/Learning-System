FROM node:20-alpine

RUN apk add --no-cache openjdk17-jre bash curl \
    && npm install -g firebase-tools

WORKDIR /firebase

COPY docker/firebase-emulator/firebase.json /firebase/firebase.json

EXPOSE 4000 8080 9099

CMD ["firebase", "emulators:start", "--only", "auth,firestore", "--project", "learningsystem-2b037"]
