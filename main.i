l = 0.01 # length scale
Gc = 3.3 # critical energy release rate
ph = 5.01 # concentration

[MultiApps]
  [damage]
    type = TransientMultiApp
    input_files = damage.i
    cli_args = 'Gc=${Gc};l=${l}'
    execute_on = 'TIMESTEP_END'
  []
[]

[Transfers]
  [from_d]
    type = MultiAppCopyTransfer
    from_multi_app = 'damage'
    variable = d
    source_variable = d
  []
  [to_psie_active]
    type = MultiAppCopyTransfer
    to_multi_app = 'damage'
    variable = 'psie_active disp_x disp_y'
    source_variable = 'psie_active disp_x disp_y'
  []
[]

[GlobalParams]
  displacements = 'disp_x disp_y'
[]

[Mesh]
  [gen]
    type = GeneratedMeshGenerator
    dim = 2
    nx = 50
    ny = 25
    ymax = 0.5
  []
  [noncrack]
    type = BoundingBoxNodeSetGenerator
    input = gen
    new_boundary = noncrack
    bottom_left = '0.5 0 0'
    top_right = '1 0 0'
  []
  [central_crack]
    type = BoundingBoxNodeSetGenerator
    input = noncrack
    new_boundary = central_crack
    bottom_left = '0 0 0'
    top_right = '0.5 0 0'
  []
  construct_side_list_from_node_list = true
[]

[Adaptivity]
  marker = marker
  initial_marker = marker
  initial_steps = 4
  stop_time = 0
  max_h_level = 4
  [Markers]
    [marker]
      type = BoxMarker
      bottom_left = '0 0 0'
      top_right = '1 0.02 0'
      outside = DO_NOTHING
      inside = REFINE
    []
  []
[]

[Variables]
  [disp_x]
  []
  [disp_y]
  []
  [HydrogenConcentration]
    type = MooseVariable
  []
[]

[AuxVariables]
  [d]
  []
  [oneway_rate]
      family = MONOMIAL
  []
  [mass_removal_Loc]
      family = MONOMIAL
  []  
  [deviatoric_strain_total]
      family = MONOMIAL
  []
[]

[Kernels]
  [solid_x]
    type = ADStressDivergenceTensors
    variable = disp_x
    component = 0
  []
  [solid_y]
    type = ADStressDivergenceTensors
    variable = disp_y
    component = 1
  []
  [pressure_x]
    type = ADPressurizedCrack
    variable = disp_x
    pressure = p
    phase_field = d
    indicator_function = I
    component = 0
  []
  [pressure_y]
    type = ADPressurizedCrack
    variable = disp_y
    pressure = p
    phase_field = d
    indicator_function = I
    component = 1
  []
  [HydrogenDiffusion]
    type = ADDamageHydrogenDiffusion
    variable = HydrogenConcentration
    initial_coefficient = 1.25
    crack_coefficient = 36
    m = 5
    phase_field = d
  []
  [Dt_hydrogen]
    type = ADTimeDerivative
    variable = HydrogenConcentration
  []
  [HydrogenSourceTerm]
    type = ADHydrogenSource
    variable = HydrogenConcentration
    gamma_hydrogen = 1
    beita_hydrogen = 2.5e-3
    k_hydrogen = 1
    Eta_chemical = 2e4
    addditional_specific_surface = 'deviatoric_strain_total'
  []
[]

[AuxKernels]
  [oneway_rate]
    type = ChemoMassRemovalRate
    C_hydrogen = 'HydrogenConcentration'
    beita_hydrogen = 2.5e-3
    k_hydrogen = 1
    variable = oneway_rate
  []
  [MassRemoval_Loc]
    type = AccumulatedMassRemoval_Loc
    RemovalRate_chemical = 'oneway_rate'
    variable = mass_removal_Loc
  []
  [deviatoric_strain_total]
    type = DeviatoricStrainInvariant
    stain_type = elastic_strain
    variable = deviatoric_strain_total
  []
[]

[ICs]
  [IC_hydrogen]
    type = ConstantIC
    variable = HydrogenConcentration
    value = 0.1
  []
[]

[BCs]
  [yfix_top]
    type = ADDirichletBC
    variable = disp_y
    boundary = top
    value = 0
  []
  [xfix_top]
    type = ADDirichletBC
    variable = disp_x
    boundary = top
    value = 0
  []
  [yfix_noncrack]
    type = ADDirichletBC
    variable = disp_y
    boundary = noncrack
    value = 0
  []
  [yfix_central]
    type = ADDirichletBC
    variable = disp_y
    boundary = central_crack
    value = 0
  []
  [inner_hydrogen]
    type = ADDirichletBC
    boundary = central_crack
    variable = HydrogenConcentration
    value = '${ph}'
  []
  [outer_hydrogen]
    type = ADNeumannBC
    boundary = 'left top right'
    variable = HydrogenConcentration
    value = 0
  []
  [symmetric_hydrogen]
    type = ADNeumannBC
    boundary = noncrack
    variable = HydrogenConcentration
    value = 0
  []
[]

[Materials]
  [pres]
    type = ADGenericFunctionMaterial
    prop_names = 'p'
    prop_values = '4e3*(1-exp(-1000*t))'
    outputs = exodus
  []
  [bulk]
    type = ADParsedMaterial
    property_name = K
    expression = '37.3e4*exp(-5.0*(mass_removal_Loc/4.5e-5))+12.6e4' # depends on the degradation law of the specific sample
    coupled_variables = 'mass_removal_Loc'
    outputs = exodus
  []
  [shear]
    type = ADParsedMaterial
    property_name = G
    expression = '50.5e4*exp(-6.18*(mass_removal_Loc/4.5e-5))+9.9e4' # depends on the degradation law of the specific sample
    coupled_variables = 'mass_removal_Loc'
    outputs = exodus
  []
  [constant]
    type = ADGenericConstantMaterial
    prop_names = 'Gc'
    prop_values = '${Gc}'
  []
  [indicator]
    type = ADDerivativeParsedMaterial
    property_name = I
    coupled_variables = 'd'
    expression = 'd'
    derivative_order = 1
  []
  [degradation]
    type = PowerDegradationFunction
    property_name = g
    expression = (1-d)^p*(1-eta)+eta
    phase_field = d
    parameter_names = 'p eta'
    parameter_values = '2 1e-6'
  []
  [strain]
    type = ADComputeSmallStrain
  []
  [elasticity]
    type = SmallDeformationIsotropicElasticity
    bulk_modulus = K
    shear_modulus = G
    phase_field = d
    degradation_function = g
    decomposition = SPECTRAL
    output_properties = 'elastic_strain psie_active d'
    outputs = exodus
  []
  [stress]
    type = ComputeSmallDeformationStress
    elasticity_model = elasticity
    output_properties = 'stress'
    outputs = exodus
  []
  [pressure_density]
    type = PressureDensity
    effective_pressure_density = p_density
    phase_field = d
    pressure = p
    indicator_function = I
  []
[]

[Postprocessors]
  [effective_pressure]
    type = ADElementIntegralMaterialProperty
    mat_prop = p_density
  []
[]

[Executioner]
  type = Transient

  solve_type = NEWTON
  
  petsc_options_iname = '-pc_type -pc_factor_mat_solver_package'
  petsc_options_value = 'lu       superlu_dist                 '
  automatic_scaling = true

  nl_rel_tol = 1e-6
  nl_abs_tol = 1e-8

  dt = 1e-5
  end_time = 3.6e-3

  dtmin = 1e-7

  fixed_point_max_its = 100
  accept_on_max_fixed_point_iteration = true
  fixed_point_rel_tol = 1e-6
  fixed_point_abs_tol = 1e-8
[]

[Outputs]
  file_base = 'pressure_sample_name_c_${ph}'
  exodus = true
  csv = true
  print_linear_residuals = false
[]
