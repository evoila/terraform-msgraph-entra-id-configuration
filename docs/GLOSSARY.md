# Entra ID tenant configuration

Configures a Microsoft Entra ID tenant to Microsoft's best practices.

## Language

**Managed user**:
A user account listed in `users`. The module owns its whole lifecycle, including deletion, even if the account existed
in the tenant before.
_Avoid_: Created user

**Directly created user**:
A managed user whose account the module creates with an initial password.
_Avoid_: Internal user, member

**Invited user**:
A managed user who joins by redeeming an invitation and signs in with their home identity. Can be of type `Guest` or
`Member`.
_Avoid_: Guest (when you mean any invited user), external user

**Initial password**:
The password a directly created user gets when the account is created. It is not managed after that.
_Avoid_: User password
