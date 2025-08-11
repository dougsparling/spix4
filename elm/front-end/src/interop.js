const websocketUrl = `${window.location.protocol === 'https:' ? 'wss' : 'ws'}://${window.location.hostname}:3000`;
let websocket = null;
let reconnectHandler = null;

export const onReady = ({ app, env }) => {

    if (app.ports && app.ports.outgoing && app.ports.incoming) {
        // Elm -> JS
        app.ports.outgoing.subscribe(({ tag, data }) => {
            switch(tag) {
                case 'wsSendLine':
                    if (websocket !== null) {
                        websocket.send(data);
                        console.log("sent", data, "to websocket")
                    }
                    break;
                default:
                    console.log("unknown outgoing message:", tag, data)
                    break;
                    
            }
            
        });

        // JS -> Elm
        connectWebSocket(app.ports.incoming.send);
    } else {
        console.log("Elm ports incorrectly configured: " + JSON.stringify(app.ports));
    }
}

function connectWebSocket(msgHandler) {
    websocket = new WebSocket(websocketUrl);

    websocket.onopen = () => {
        console.log('WebSocket Connected');
        clearInterval(reconnectHandler);
        reconnectHandler = null;
    };

    websocket.onmessage = (event) => {
        console.log('Message received:', event.data);
        msgHandler(event.data)
    };

    websocket.onclose = (event) => {
        console.log('WebSocket Disconnected:', event.code, event.reason);
        if (reconnectHandler !== null) {
            reconnectHandler = setInterval(connectWebSocket, 3000, msgHandler);
        }
    };

    websocket.onerror = (error) => {
        console.error('WebSocket Error:', error);
        websocket.close(); // Close the connection to trigger onclose and reconnection logic
    };
}