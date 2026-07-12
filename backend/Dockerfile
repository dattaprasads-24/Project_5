FROM node:18-alpine

WORKDIR /app

# Direct packages container aat initialize trigger commands 
RUN npm init -y && npm install express cors mysql2

# Core app backend orchestration files parameters context target copy settings
COPY . .

EXPOSE 5000

CMD ["node", "server.js"]
