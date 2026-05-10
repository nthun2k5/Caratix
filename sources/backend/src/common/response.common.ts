export interface ApiResponse<T> {
  statusCode: number;
  message: string;
  data: T;
}

/**
 * Standard utility function to create a consistent API response
 */
export function responseSuccess<T>(
  data: T,
  message: string = 'Success',
  statusCode: number = 200,
): ApiResponse<T> {
  return {
    statusCode,
    message,
    data,
  };
}

/**
 * Standard utility function for error responses (optional, but good to have)
 */
export function responseError(
  message: string,
  statusCode: number = 400,
  data: any = null,
): ApiResponse<any> {
  return {
    statusCode,
    message,
    data,
  };
}
