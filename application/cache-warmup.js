// Espera acotada por el worker. Un fallo del refresco no hace indisponible la lectura SQL.
export async function waitForCacheWarmup({
  refresh,
  read,
  wait = ms => new Promise(resolve => setTimeout(resolve, ms)),
  attempts = 8,
  delayMs = 50,
}) {
  try {
    await refresh();
    for (let i = 0; i < attempts; i += 1) {
      await wait(delayMs);
      const cached = await read();
      if (cached) return cached;
    }
  } catch {
    // Si falla AMQP o Redis, el llamador puede consultar Galera directamente.
  }
  return null;
}
