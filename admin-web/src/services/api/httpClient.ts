import { ENV } from '@/config/env';

export class ApiError extends Error {
  status: number;
  constructor(message: string, status: number) {
    super(message);
    this.name = 'ApiError';
    this.status = status;
  }
}

class HttpClient {
  private baseUrl: string;

  constructor(baseUrl: string) {
    this.baseUrl = baseUrl;
  }

  private getAuthHeaders(): HeadersInit {
    const token = localStorage.getItem('sahayak_admin_token');
    return {
      ...(token ? { Authorization: `Bearer ${token}` } : {}),
    };
  }

  async request<T>(path: string, options: RequestInit = {}): Promise<T> {
    const url = `${this.baseUrl}${path}`;
    let response: Response;
    try {
      response = await fetch(url, {
        ...options,
        headers: {
          ...(options.body instanceof FormData ? {} : { 'Content-Type': 'application/json' }),
          ...this.getAuthHeaders(),
          ...(options.headers || {}),
        },
      });
    } catch (error) {
      if (error instanceof DOMException && error.name === 'AbortError') throw error;
      throw new ApiError((options.method || 'GET') === 'GET'
        ? 'Could not connect. Please check your internet and try again.'
        : 'Connection lost. We could not confirm if your request completed. Please check before trying again.', 0);
    }

    if (!response.ok) {
      let message: string | undefined;
      try {
        const parsed: unknown = await response.json();
        if (response.status < 500 && parsed && typeof parsed === 'object' &&
            'success' in parsed && parsed.success === false &&
            'message' in parsed && typeof parsed.message === 'string' &&
            parsed.message.trim() && parsed.message.length <= 200 && !/[<>\r\n]/.test(parsed.message)) {
          message = parsed.message;
        }
      } catch {
        // Proxies can return non-JSON error responses.
      }
      const fallback = response.status === 401 ? 'Please sign in again to continue.'
        : response.status === 403 ? 'You do not have permission to do this.'
        : response.status === 404 ? 'We could not find what you requested.'
        : response.status === 429 ? 'Too many requests. Please wait a moment and try again.'
        : response.status < 500 ? 'The request could not be completed. Please check your details and try again.'
        : (options.method || 'GET') === 'GET'
          ? 'Something went wrong on our end. Please try again later.'
          : 'We could not confirm if your request completed. Please check before trying again.';
      if (response.status === 401 && !path.startsWith('/auth/login')) {
        localStorage.removeItem('sahayak_admin_token');
        localStorage.removeItem('sahayak_admin_session');
        if (window.location.pathname !== '/login') window.location.assign('/login?reason=session-expired');
      }
      throw new ApiError(message || fallback, response.status);
    }

    if (response.status === 204) {
      return undefined as T;
    }

    let body: unknown;
    try {
      body = await response.json();
    } catch {
      throw new ApiError('We could not process the response. Please try again.', response.status);
    }
    // Backend responses are wrapped in { success, data, message }; unwrap them here.
    if (body && typeof body === 'object' && 'success' in body && 'data' in body) {
      return body.data as T;
    }
    return body as T;
  }

  get<T>(path: string): Promise<T> {
    return this.request<T>(path, { method: 'GET' });
  }

  post<T>(path: string, body?: unknown): Promise<T> {
    return this.request<T>(path, {
      method: 'POST',
      body: body !== undefined ? JSON.stringify(body) : undefined,
    });
  }

  postFile<T>(path: string, file: File): Promise<T> {
    const body = new FormData();
    body.append('file', file);
    return this.request<T>(path, { method: 'POST', body });
  }

  put<T>(path: string, body?: unknown): Promise<T> {
    return this.request<T>(path, {
      method: 'PUT',
      body: body !== undefined ? JSON.stringify(body) : undefined,
    });
  }

  patch<T>(path: string, body?: unknown): Promise<T> {
    return this.request<T>(path, {
      method: 'PATCH',
      body: body !== undefined ? JSON.stringify(body) : undefined,
    });
  }

  delete<T>(path: string): Promise<T> {
    return this.request<T>(path, { method: 'DELETE' });
  }
}

export const httpClient = new HttpClient(ENV.API_BASE_URL);
