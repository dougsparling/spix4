export const onReady = ({ app, env }) => {

    if (app.ports && app.ports.outgoing && app.ports.incoming) {
        // Elm -> JS
        app.ports.outgoing.subscribe(({ tag, data }) => {
            // TODO write up to websocket... somehow?
            console.log(tag, data)
        });

        // JS -> Elm
        connectWebSocket(app.ports.incoming.send);
    } else {
        console.log("Elm ports incorrectly configured: " + JSON.stringify(app.ports));
    }
}

const websocketUrl = `${window.location.protocol === 'https:' ? 'wss' : 'ws'}://${window.location.hostname}:3000`;

function connectWebSocket(msgHandler) {
    console.log("connectWebSocket: " + websocketUrl)
    const websocket = new WebSocket(websocketUrl);
    let reconnectHandler = null;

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
            reconnectHandler = setInterval(connectWebSocket, 3000);
        }
    };

    websocket.onerror = (error) => {
        console.error('WebSocket Error:', error);
        websocket.close(); // Close the connection to trigger onclose and reconnection logic
    };
}