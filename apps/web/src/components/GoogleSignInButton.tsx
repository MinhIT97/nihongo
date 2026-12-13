import React, { useEffect, useRef } from 'react';

interface GoogleCredentialResponse {
  credential?: string;
}

declare global {
  interface Window {
    google?: {
      accounts?: {
        id?: {
          initialize: (cfg: {
            client_id: string;
            callback: (resp: GoogleCredentialResponse) => void;
          }) => void;
          renderButton: (
            el: HTMLElement,
            options: {
              theme?: string;
              size?: string;
              shape?: string;
              text?: string;
              width?: number;
              locale?: string;
            }
          ) => void;
        };
      };
    };
  }
}

export const GoogleSignInButton: React.FC<{
  clientId: string;
  onToken: (idToken: string) => void;
}> = ({ clientId, onToken }) => {
  const btnRef = useRef<HTMLDivElement | null>(null);
  const callbackRef = useRef(onToken);

  useEffect(() => {
    callbackRef.current = onToken;
  }, [onToken]);

  useEffect(() => {
    if (!clientId || !btnRef.current) return;
    let cancelled = false;

    const tryRender = () => {
      if (cancelled || !btnRef.current) return false;
      const gsi = window.google?.accounts?.id;
      if (!gsi) return false;

      btnRef.current.innerHTML = '';
      gsi.initialize({
        client_id: clientId,
        callback: (resp) => {
          if (resp.credential) {
            callbackRef.current(resp.credential);
          }
        },
      });
      gsi.renderButton(btnRef.current, {
        theme: 'outline',
        size: 'large',
        shape: 'pill',
        text: 'continue_with',
        width: 320,
        locale: 'vi',
      });
      return true;
    };

    if (!tryRender()) {
      const timer = window.setInterval(() => {
        if (tryRender()) window.clearInterval(timer);
      }, 250);
      return () => {
        cancelled = true;
        window.clearInterval(timer);
      };
    }

    return () => {
      cancelled = true;
    };
  }, [clientId]);

  return <div ref={btnRef} className="flex min-h-[44px] justify-center" />;
};
