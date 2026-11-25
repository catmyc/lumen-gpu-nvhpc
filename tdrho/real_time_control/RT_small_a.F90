!
! License-Identifier: GPL
!
! Copyright (C) 2006 The Yambo Team
!
! Authors (see AUTHORS file for details): AM CA DS
!
! External fields:
!
! SIN:      E(t)=\theta(t) * sin(t)
! SOFTSIN:  E(t)= (c*t^2 + b*t^3 + a*t^4 )* sin(t)  and 0 for t<=0
! DELTA:    E(t)= \delta(t)
! GAUSS:    E(t)= exp((t-t_o)^2/(2*sigma^2))
! THETA:    E(t)= \theta(t)
! RES:      E(t)= \theta(t)*exp(-i\omega t)
! ANTIRES:  E(t)= \theta(t)*exp(i\omega t)
! PULSE:    E(t)=(T-T_0 + sigma)**2 *(T-T_0 -sigma)**2/sigma**4 * cos(w t)
! QSSIN:    E(t)= exp((t-t_o)^2/(2*sigma^2))*sin(w t)
! SPULSE:   E(t)=((T-T_0)**2 - sigma**2)**2/sigma**4*cos(w t)
! PHHG:     E(t)=sin^2(\pi*(T-T_0)/sigma)*cos( w * t) 
! QSFIELD:  see below
! FROMFILE: shape of the electric field from file
!
! Linear frequency chirp coded for QSSIN pulse: 
! (see also https://www.rp-photonics.com/chirp.html)
!
!    s_sigma_chirp=sigma**2/(2.*(sigma**4+chirp**4))
!    c_sigma_chirp=chirp**2/(2.*(sigma**4+chirp**4))
!    sigma_eff=sqrt((sigma**4+chirp**4)/sigma**2)=sqrt(1./(2.*s_sigma_chirp))
!
!    sin(omega*(T-T0)+c_sigma_chirp*(T-T_0)**2) * exp(-(T-T_0)**2/(2.*sigma_eff**2) )
!
!   = [ exp( cI*(omega*(T-T0))*exp( cI*c_sigma_chirp*(T-T_0)**2) 
!      -exp(-cI*(omega*(T-T0))*exp(-cI*c_sigma_chirp*(T-T_0)**2) ]
!      * exp(-(T-T_0)**2 * s_sigma_chirp ) / 2.
!
!   = [ exp( cI*(omega*(T-T0))* exp( (s_sigma_chirp+cI*c_sigma_chirp) *(T-T_0)**2)
!     - exp(-cI*(omega*(T-T0))* exp( (s_sigma_chirp-cI*c_sigma_chirp) *(T-T_0)**2) ]
!
!      
!> Construction of the time-dependent external field $a(t)$.
!>
!> The vector potential $\mathbf{A}(t)$ is defined in atomic units as:
!> $$ \mathbf{A}(t) = -\frac{c}{\omega} E_0 \mathbf{a}(t) $$
!> where $E_0$ is the field strength, related to the intensity $I$ by:
!> $$ E_0 = \sqrt{\frac{4\pi I}{c}} $$
!> with $c$ being the `SPEED_OF_LIGHT`.
!>
!> Various shapes for $a(t)$ are implemented:
!> - **SIN**: $a(t) = \sin(\omega t)$
!> - **GAUSS**: $a(t) = \exp(-(t-t_0)^2/(2\sigma^2))$
!> - **QSSIN**: $a(t) = \exp(-(t-t_0)^2/(2\sigma^2)) \sin(\omega t)$
!> - **PHHG**: $\sin^2(\pi(t-t_0)/\sigma)\cos(\omega t)$
!> - **DELTA**: $E(t) = E_0 \delta(t-t_0)$, results in $a(t)=1$ for `order=0`.
!>
!> The routine returns different orders:
!> - `order=0`: Vector potential $a(t)$
!> - `order=1`: Electric field $e(t) = \frac{1}{c} \frac{dA}{dt}$
!> - `order=2`: Time derivative of the electric field
function small_a(T,dt,E_field,order,envelop_only)
  !
  ! The vector potential is generally written as
  !
  !  order=0  A (t)=-cEo  a (t) theta(t)
  !  order=1  A'(t)=-cEo (a'(t) theta(t)+a (t) delta(t))
  !  order=2  A"(t)=-cEo (a"(t) theta(t)+a'(t) delta(t)-a(t) sign(t))
  !
  ! the functions theta,delta and sign can be the standard distributions
  ! or more fancy functions that can mimic the distributions.
  !
  ! Note that A is evolved using A''(t) starting from A(0) and A'(0). 
  !
  use X_m,       ONLY:global_gauge
  use pars,      ONLY:SP,DP,schlen,pi_DP,cI_DP,cONE_DP,cZERO_DP
  use units,     ONLY:FS2AUT
  use stderr,    ONLY:STRING_split
  use wrapper,   ONLY:FADEVA
  use functions, ONLY:theta_function
  use fields,    ONLY:ext_field,get_field_file_index,field_from_file_dt,&
  &                   field_from_file,n_fields_defs_max
  !
  implicit none
  !
  complex(DP), dimension(2) :: small_a
  !
  type(ext_field), intent(inout)   ::E_field
  !
  real(DP), intent(in)  ::T,dt
  integer,  intent(in)  ::order
  logical,  intent(in), optional :: envelop_only
  !
  ! Workspace
  !
  real(DP)          ::damp_func,a,b,c,sarg,WT,Tl
  !
  integer           ::i1,i_fr,i_T,i_field,i_file,n_fields
  real(DP)          ::Tloc,T_0_fac,T_0,W_0,sigma,chirp,sigma_eff,s_sigma_chirp,c_sigma_chirp,der_fac, &
  &                   WtimesT,EXPf,fr_shift(2),W_field,W_field_m1,cos_wt,sin_wt
  complex(DP)       ::f_now,f_t(2),f0t,f1t,cZ,cS,exp_iwt,erfi_z,fad_p,fad_m
  character(schlen) ::field_defs(n_fields_defs_max)
  logical           ::envelop_only_
  !
  ! Zeroing
  !
  small_a=cZERO_DP
  f_t=cZERO_DP
  damp_func=1._DP
  !
  envelop_only_=.false.
  if(present(envelop_only)) envelop_only_=envelop_only
  !
  if(trim(E_field%ef_pol)=="linear"  ) n_fields=1
  if(trim(E_field%ef_pol)=="circular") n_fields=2
  !
  ! Field parameters
  !
  sigma=E_field%width
  chirp=E_field%chirp
  !
  s_sigma_chirp=cZERO_DP
  c_sigma_chirp=cZERO_DP
  !
  if (abs(sigma)>0._DP .or. abs(chirp)>0._DP) then
    s_sigma_chirp=sigma**2/(2._DP*(sigma**4+chirp**4))
    c_sigma_chirp=chirp**2/(2._DP*(sigma**4+chirp**4))
  endif
  !
  sigma_eff=sqrt((sigma**4+chirp**4)/sigma**2)
  !
  field_defs=""
  call STRING_split(trim(E_field%ef_name),field_defs)
  !
  Tloc=T
  if( index(field_defs(1),"RECT")>0 .and. order==0 .and. abs(T)>=sigma) Tloc=sigma
  !
  select case( trim(field_defs(1)) )
    case('STATIC','RECT','RECTSIN','SIN','DELTA')
      ! Fields which do not need T_0
      W_0=0._DP
      T_0=0._DP
      damp_func=1._DP
      ! DEBUG <
      ! damping for sin 
      !if (sigma>0._DP) then
      !  T_0=5*sigma
      !  damp_func=1._DP
      !  if (T<T_0)             damp_func=exp( (T-T_0)/sigma)
      !  if (T>NE_tot_time-T_0) damp_func=exp(-(T-NE_tot_time+T_0)/sigma)
      !endif
      ! DEBUG >
    case('FROM_FILE')
      i_file=get_field_file_index(field_defs(2))
      T_0=field_from_file(1,1,i_file)*FS2AUT
      W_0=0._DP
      damp_func=1._DP
    case('SOFTSIN','THETA')
      ! Fields which do not need T_0 and with damp_func
      W_0=0._DP
      T_0=0._DP
      a =  3._DP/sigma**4 
      b = -8._DP/sigma**3
      c =  6._DP/sigma**2
      damp_func=1._DP
      if(real(T)<sigma.and.sigma>0._DP) damp_func=(a*T**4 + b*T**3 + c*T**2) 
    case('GAUSS','QSSIN','QSFIELD','PULSE','SPULSE')
      ! Fields which need T_0
      W_0=E_field%frequency
      T_0_fac=3._DP*sigma_eff
      if(trim(field_defs(2))=="1SIGMA" .or. trim(field_defs(3))=="1SIGMA") T_0_fac=1._DP*sigma_eff
      if(trim(field_defs(2))=="2SIGMA" .or. trim(field_defs(3))=="2SIGMA") T_0_fac=2._DP*sigma_eff
      if(trim(field_defs(2))=="3SIGMA" .or. trim(field_defs(3))=="3SIGMA") T_0_fac=3._DP*sigma_eff
      if(trim(field_defs(2))=="4SIGMA" .or. trim(field_defs(3))=="4SIGMA") T_0_fac=4._DP*sigma_eff
      if(trim(field_defs(2))=="5SIGMA" .or. trim(field_defs(3))=="5SIGMA") T_0_fac=5._DP*sigma_eff
      T_0=pi_DP/W_0*(real(nint(W_0/pi_DP*T_0_fac),DP))
      if( index(field_defs(1),"PULSE")>0.or.index(field_defs(1),"GAUSS")>0 ) T_0=T_0_fac
  end select
  !
  ! Initial and relative phases control
  fr_shift(1)=0._DP
  fr_shift(2)=pi_DP/2._DP
  do i1=1,n_fields_defs_max
    if( trim(field_defs(i1))=="PHPI180") fr_shift(:)=fr_shift(:)+pi_DP             ! 180 deg
    if( trim(field_defs(i1))=="PHPI120") fr_shift(:)=fr_shift(:)+pi_DP*2._DP/3._DP ! 120 deg
    if( trim(field_defs(i1))=="PHPI90")  fr_shift(:)=fr_shift(:)+pi_DP/2._DP       ! 90 deg
    if( trim(field_defs(i1))=="PHPI60")  fr_shift(:)=fr_shift(:)+pi_DP/3._DP       ! 60 deg
    if( trim(field_defs(i1))=="PHPI30")  fr_shift(:)=fr_shift(:)+pi_DP/6._DP       ! 30 deg
    if( trim(field_defs(i1))=="PHPI20")  fr_shift(:)=fr_shift(:)+pi_DP/9._DP       ! 20 deg
  enddo
  !
  E_field%To=T_0
  !
  do i_field=1,n_fields
    !
    W_field=E_field%frequency
    W_field_m1=1._DP/W_field
    if(W_field> 0._DP) W_field_m1=1._DP/W_field
    if(W_field==0._DP) W_field_m1=0._DP
    der_fac=W_field+2._DP*c_sigma_chirp*(Tloc-T_0)
    !
    ! The frequency shift is applied in two cases
    ! (i n_fields=2) to have a circular polarized pulse, and
    WtimesT=W_field*(Tloc-T_0)+fr_shift(i_field)
    ! each frequency has a different initial phase
    if(chirp>0._DP) WtimesT=WtimesT+c_sigma_chirp*(Tloc-T_0)**2
    !
    if (envelop_only_) then
      f0t=cONE_DP ; f1t=cONE_DP
    else
      ! CONTROL RES / ANTIRES case
      cos_wt=cos(WtimesT) ; sin_wt=sin(WtimesT); exp_iwt=cos_wt+cI_DP*sin_wt
      ! f1t=-f0t'
      f0t=cmplx(cos_wt,0._DP,kind=DP) ; f1t=cmplx(sin_wt,0._DP,kind=DP)
      if(trim(field_defs(2))=="ANTIRES")     then ; f0t= 0.5_DP*      exp_iwt  ; f1t=-cI_DP*0.5_DP*      exp_iwt   ; endif
      if(trim(field_defs(2))=="RES")         then ; f0t= 0.5_DP*conjg(exp_iwt) ; f1t= cI_DP*0.5_DP*conjg(exp_iwt)  ; endif
    endif
    !
    EXPf=exp(-(T-T_0)**2/(2._DP*sigma_eff**2) )
    !
    select case( trim(field_defs(1)) )
    case('FROM_FILE')
      i_T=nint((T-T_0)/field_from_file_dt)+1
      if (i_T<=0.or.envelop_only_) then
        f_now=0
      else
        if (order==0 ) f_now=field_from_file(i_T,2+(i_field-1),i_file)
        if (order==1 ) f_now=field_from_file(i_T,4+(i_field-1),i_file)
        if (order==2 ) f_now=field_from_file(i_T,6+(i_field-1),i_file)
      endif
      !
    case('STATIC')
      if (order==0 ) f_now=T
      if (order==1 ) f_now=1._DP
      if (order==2 ) f_now=0._DP
      !
    case('RECT')
      if (order==0 ) f_now= Tloc
      if (order==1 ) f_now= theta_function(real(sigma-T,SP),real(dT,SP),0) ! theta function
      if (order==2 ) f_now=-theta_function(real(sigma-T,SP),real(dT,SP),1) ! delta function
      !
    case('RECTSIN')
      if (chirp>0._DP) call error("chirp not implemented with "//trim(field_defs(1)))
      if (order==0 ) f_now=-(f0t-1._DP)*W_field_m1
      if (order==1 ) f_now= theta_function(real(sigma-T,SP),real(dT,SP),0)*f1t     ! theta function
      if (order==2 ) f_now=-theta_function(real(sigma-T,SP),real(dT,SP),1)*f1t  &  ! delta function
                          &+theta_function(real(sigma-T,SP),real(dT,SP),0)*f0t*der_fac
      !
    case('SIN')
      if (chirp>0._DP) call error("chirp not implemented with "//trim(field_defs(1)))
      if (order==0 ) f_now=-damp_func*(f0t-1._DP)*W_field_m1
      if (order==1 ) f_now=+damp_func* f1t
      if (order==2 ) f_now=+damp_func* f0t       *der_fac
      !
    case('SOFTSIN')
      if (chirp>0._DP) call error("chirp not implemented with "//trim(field_defs(1)))
      if (order==-1) f_now=-2
      if (order== 0) f_now=-damp_func*(f0t-1._DP)*W_field_m1
      if (order== 1) f_now=+damp_func* f1t
      if (order== 2) f_now=+damp_func* f0t       *der_fac
      !
    case('THETA')
      if (order==0 ) f_now=damp_func*T
      if (order==1 ) f_now=damp_func
      if (order==2 ) f_now=0._DP
      !
    case('DELTA')
      if (order==-1) f_now=1._DP
      if (order==0 ) f_now=1._DP
      if (order> 0 ) f_now=0._DP
      !
    case('PHHG')
      if (chirp>0._DP) call error("chirp not implemented with "//trim(field_defs(1)))
      sarg=pi_DP*(T-T_0)/sigma     
      WT  =W_field*T
      if(T-T_0<=0.0.or.T-T_0>=sigma.and.order>0) then
        f_now=0.0
      elseif(T-T_0>=sigma.and.order==0) then
        Tl=sigma+T_0
        WT  =W_field*Tl
        f_now=-(sigma*sin(((sigma*W_field+2*pi_DP)*Tl-2*pi_DP*T_0)/sigma))/(4*(sigma*W_field+2*pi_DP))  & 
        & -(sigma*sin(((sigma*W_field-2*pi_DP)*Tl+2*pi_DP*T_0)/sigma))/(4*(sigma*W_field-2*pi_DP))+sin(WT)/(2*W_field)
      else
        if (order==0 ) f_now=-(sigma*sin(((sigma*W_field+2*pi_DP)*T-2*pi_DP*T_0)/sigma))/(4*(sigma*W_field+2*pi_DP)) &
        &  -(sigma*sin(((sigma*W_field-2*pi_DP)*T+2*pi_DP*T_0)/sigma))/(4*(sigma*W_field-2*pi_DP))+sin(WT)/(2*W_field)
        if (order==1 ) f_now=sin(sarg)**2*cos(WT)
        if (order==2 ) f_now=(2*pi_DP*cos(WT)*cos(sarg)*sin(sarg))/sigma-W_field*sin(WT)*sin(sarg)**2
      endif
      !
    case('GAUSS')
      if (order==0 ) f_now= sigma_eff*sqrt(pi_DP/2._DP)* ( erf( (T-T_0)/(sigma_eff*sqrt(2._DP)) )+1._DP )
      if (order==1 ) f_now= Expf
      if (order==2 ) f_now=-Expf*(T-T_0)/sigma_eff**2
      !
    case('QSSIN')
      !
      ! W    =FADEVA function
      ! W(-z)=exp(-z^2)*(1-  erf (i*z))
      !      =exp(-z^2)*(1-i*erfi( z ))
      !
      ! ERFI(z)=i*(exp(z^2)*W(-z)-1)
      !
      if (trim(global_gauge)=="velocity" .and. chirp>0._DP) &
      &  call error("chirp not implemented with QSSIN and velocity gauge")
      !
      cZ=(sigma**2*W_field-cI_DP*(T-T_0))/(sigma*sqrt(2._DP))
      cS=cmplx(W_field**2*sigma**2/2._DP,fr_shift(i_field),DP)
      !           
      if (order==0 .and. trim(global_gauge)=="velocity" ) then
        fad_p=cmplx(FADEVA(cmplx(-cZ,kind=SP)),kind=DP)
        fad_m=cmplx(FADEVA(cmplx(-conjg(cZ),kind=SP)),kind=DP)
        erfi_z=-sqrt(pi_DP/2._DP)*sigma/2._DP*cI_DP*( (exp(cZ**2-cS)*fad_p-exp(-cS)) + &
        &                                            (exp(conjg(cZ)**2-conjg(cS))*fad_m-exp(-conjg(cS))) )
      endif
      if (order==0 .and. trim(global_gauge)=="length" )   erfi_z=cZERO_DP
      !
      if (order==0 ) f_now= erfi_z
      if (order==1 ) f_now=                     f1t              *EXPf
      if (order==2 ) f_now=(der_fac*f0t-(T-T_0)*f1t/sigma_eff**2)*EXPf
      !
    case('QSFIELD')
      !
      if (order==0 ) f_now=                      f1t          *EXPf
      if (order==1 ) f_now=( der_fac*f0t-(T-T_0)*f1t/sigma**2)*EXPf
      if (order==2 ) f_now=(-der_fac*f1t-f1t/sigma**2                           &
                     &             -der_fac*(T-T_0)*f1t/sigma**2                &
                     &             -(T-T_0)*(der_fac*f0t-(T-T_0)*f1t/sigma**2)/sigma**2)*EXPf
      f_now=f_now/der_fac
      !
    case('PULSE')
      if (chirp>0._DP) call error("chirp not implemented with "//trim(field_defs(1)))
      !
      if(abs((T-T_0))< sigma) then
        if (order==0 ) f_now= 0._DP
        if (order==1 ) f_now=       (T-T_0 + sigma)**2 *(T-T_0 -sigma)**2/sigma**4 *f0t
        if (order==2 ) f_now=(4._DP*(T-T_0 + sigma)    *(T-T_0 -sigma)**2/sigma**4)*f0t &
        &                   -(1._DP*(T-T_0 + sigma)**2 *(T-T_0 -sigma)**2/sigma**4)*W_field*f1t
      endif
      !
    case('SPULSE')
      if (chirp>0._DP) call error("chirp not implemented with "//trim(field_defs(1)))
      T_0=sigma
      W_0=W_field
      f_now=cZERO_DP
      if(abs((T-T_0))< sigma) then
        if (order==0 ) f_now=(4.0*W_0*(T-T_0)*f0t*(-sigma**2*W_0**2+W_0**2*(T-T_0)**2-6.0)   &
        &+f1t*(sigma**4*W_0**4-2.0*sigma**2*W_0**2*(W_0**2*(T-T_0)**2-2.0)+W_0**4*(T-T_0)**4-12.0* &
        & W_0**2*(T -T_0)**2+24))/W_0**5/sigma**4+                                                 &
        &   ((4.0*W_0*sigma*f0t*(-sigma**2*W_0**2+W_0**2*sigma**2-6.0)                             &
        &+f1t*(sigma**4*W_0**4-2.0*sigma**2*W_0**2*(W_0**2*sigma**2-2.0)+W_0**4*sigma**4-12.0*     &
        &               W_0**2*sigma**2+24))/W_0**5/sigma**4) 
        if (order==1 ) f_now=((T-T_0)**2 - sigma**2)**2/sigma**4*f0t
        if (order==2 ) f_now=(2._DP*(T-T_0 + sigma)    *(T-T_0 -sigma)**2/sigma**4                 &
        &                          +2._DP*(T-T_0 + sigma)**2 *(T-T_0 -sigma)   /sigma**4 )    *f0t &
        &                          -      (T-T_0 + sigma)**2 *(T-T_0 -sigma)**2/sigma**4  *W_0*f1t
      endif
    end select
    !
    f_t(i_field)=f_t(i_field)+f_now
    !
  enddo
  !
  small_a=f_t
  !
end function small_a
!
function small_a_frequency(W_i,E_field,iErr)
  !
  use pars,      ONLY:SP,cZERO,cI,pi,schlen
  use stderr,    ONLY:STRING_split
  use fields,    ONLY:ext_field,n_fields_defs_max
  !
  implicit none
  !
  complex(SP) :: small_a_frequency
  !
  type(ext_field)   :: E_field
  complex(SP)       :: W_i
  integer           :: iErr
  !
  real(SP)          ::W_0
  complex(SP)       ::local_a(2)
  character(schlen) ::field_defs(n_fields_defs_max)
  !
  iErr=-1
  local_a=cZERO
  !
  field_defs=""
  call STRING_split(trim(E_field%ef_name),field_defs)
  !
  W_0=E_field%frequency
  select case( trim(field_defs(1)) )
  case('SIN')
    iErr=0
    local_a(1)=local_a(1)+(1._SP/(W_i-W_0)                 -1._SP/W_0)/2._SP  ! RES
    local_a(2)=local_a(2)+(               -1._SP/(W_i+W_0) -1._SP/W_0)/2._SP  ! ARES
  case('DELTA')
    iErr=0
    local_a=1._SP/2._SP
  end select
  !
  if(trim(field_defs(2))==    'RES') local_a(2)=0._SP
  if(trim(field_defs(2))=='ANTIRES') local_a(1)=0._SP
  !
  small_a_frequency=local_a(1)+local_a(2)
  !
end function small_a_frequency
