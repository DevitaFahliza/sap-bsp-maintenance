* =================================================================
* SESSION DESTROYER MACHINE (LOGOUT CLEANUP)
* =================================================================
DATA: lv_session TYPE string.
lv_session = runtime->session_id.

" 1. Destroy Cookie in SAP Server memory (New Security System)
cl_bsp_server_side_cookie=>delete_server_cookie(
  EXPORTING
    name                  = 'AUTH_COOKIE'
    application_name      = runtime->application_name
    application_namespace = runtime->application_namespace
    username              = space
    session_id            = lv_session
).

" 2. Destroy remaining Client-Side Cookie in browser (Legacy Code)
response->delete_cookie( name = 'LOGIN_NIK' ).