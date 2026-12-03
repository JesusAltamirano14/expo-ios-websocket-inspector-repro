const http = require('node:http');
const { WebSocketServer } = require('ws');

const server = http.createServer((_request, response) => {
  response.writeHead(200).end('ok');
});
const sockets = new WebSocketServer({ server });
sockets.on('connection', (socket, request) => {
  console.log(request.url, 'HTTP 101 sent');
  socket.on('ping', () => console.log(request.url, 'ping received'));
  socket.on('error', (error) => console.error(error.message));
});
server.listen(18765, '127.0.0.1', () => console.log('Listening on 127.0.0.1:18765'));
