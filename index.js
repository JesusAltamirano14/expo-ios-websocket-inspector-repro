import React, { useEffect, useState } from 'react';
import { Button, Text, View } from 'react-native';
import { registerRootComponent, requireNativeModule } from 'expo';

const socket = requireNativeModule('SocketProbe');

function App() {
  const [result, setResult] = useState('Running…');
  async function run() {
    setResult('Running…');
    try {
      const normal = await socket.probe(false);
      const control = await socket.probe(true);
      const text = `Default session: ${normal}\nOnly the inspector excluded: ${control}`;
      setResult(text);
      console.log(text);
    } catch (error) {
      setResult(String(error));
    }
  }
  useEffect(() => { void run(); }, []);
  return (
    <View style={{ flex: 1, justifyContent: 'center', padding: 32, gap: 16 }}>
      <Text selectable>{result}</Text>
      <Button title="Run again" onPress={run} />
    </View>
  );
}

registerRootComponent(App);
