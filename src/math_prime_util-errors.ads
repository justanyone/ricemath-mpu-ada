--  Exceptions corresponding to documented MPU croak cases.
package Math_Prime_Util.Errors is
   Lucas_Parameter_Exceeded : exception;
   Maximum_Roots_Exceeded : exception;
   --  Util.pm prime_set_config croaks: an unknown key, an invalid value,
   --  clearing secure, or changing a key that secure locks.
   Configuration_Error : exception;
end Math_Prime_Util.Errors;
