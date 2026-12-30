import React from 'react';

const ACTIVITY = [
  ['Achol Deng', 'Family wallet', '−15,000.00'],
  ['Konyo Market', 'QR payment', '−8,200.00'],
  ['Majok Garang', 'Received', '+40,000.00'],
];

/** The BeelaPay app's home screen, drawn in HTML so it stays sharp at any size. */
export function Smartphone() {
  return (
    <div className="smartphone" role="img" aria-label="The BeelaPay app showing a pound wallet, a dollar wallet and recent payments">
      <div className="screen" aria-hidden="true">
        <p className="hello">Welcome back, Nyandeng</p>
        <div className="balance">
          <span>Pound wallet</span>
          <strong>248,500.00 <small>SSP</small></strong>
        </div>
        <div className="balance usd">
          <span>Dollar wallet</span>
          <strong>320.00 <small>USD</small></strong>
        </div>
        <div className="actions"><span>Send</span><span>Exchange</span><span>Scan</span></div>
        <p className="recent">Recent</p>
        {ACTIVITY.map(([name, note, amount]) => (
          <div className="entry" key={name}>
            <span><b>{name}</b>{note}</span>
            <b className={amount.startsWith('+') ? 'in' : undefined}>{amount}</b>
          </div>
        ))}
      </div>
    </div>
  );
}
